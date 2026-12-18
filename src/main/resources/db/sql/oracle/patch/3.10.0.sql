-- 3.10.0

-- Rimozione connettore FTP dall'intermediario: eliminazione dei connettori
-- FTP censiti nella tabella connettori e drop della colonna cod_connettore_ftp
-- dalla tabella intermediari.
-- La DELETE va eseguita solo se la colonna c'e' ancora: riapplicando la patch a
-- un'installazione gia' alla 3.10 la colonna e' stata eliminata poco sotto, e la
-- sottoquery fallirebbe. Lo statement e' dinamico perche' altrimenti il
-- riferimento alla colonna assente sarebbe un errore di compilazione, che la
-- guardia non eviterebbe.
DECLARE
    n NUMBER;
BEGIN
    SELECT COUNT(*) INTO n FROM user_tab_columns
     WHERE table_name = 'INTERMEDIARI' AND column_name = 'COD_CONNETTORE_FTP';
    IF n > 0 THEN
        EXECUTE IMMEDIATE 'DELETE FROM connettori WHERE cod_connettore IN (SELECT cod_connettore_ftp FROM intermediari WHERE cod_connettore_ftp IS NOT NULL)';
    END IF;
END;
/

-- Oracle non supporta IF EXISTS su ALTER TABLE ... DROP COLUMN:
-- blocco PL/SQL idempotente che ignora ORA-00904 (colonna gia' assente).
BEGIN
    EXECUTE IMMEDIATE 'ALTER TABLE intermediari DROP COLUMN cod_connettore_ftp';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -904 THEN
            RAISE;
        END IF;
END;
/

-- Tracciamento dell'IP del richiedente sull'audit trail.
-- Oracle non supporta IF NOT EXISTS su ADD: blocchi PL/SQL idempotenti che
-- ignorano ORA-01430 (colonna gia' presente), come per operatori.preferenze
-- piu' sotto.
BEGIN
    EXECUTE IMMEDIATE 'ALTER TABLE gp_audit ADD (ip_richiedente VARCHAR2(45 CHAR))';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -1430 THEN
            RAISE;
        END IF;
END;
/

-- Integrazione a SEND: attualizzazione dell'importo della pendenza
-- con le spese di notifica sostenute tramite SEND.
BEGIN
    EXECUTE IMMEDIATE 'ALTER TABLE versamenti ADD send_abilitato NUMBER DEFAULT 0 NOT NULL';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -1430 THEN
            RAISE;
        END IF;
END;
/

BEGIN
    EXECUTE IMMEDIATE 'ALTER TABLE versamenti ADD send_importo_totale BINARY_DOUBLE';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -1430 THEN
            RAISE;
        END IF;
END;
/

BEGIN
    EXECUTE IMMEDIATE 'ALTER TABLE versamenti ADD send_data_aggiornamento TIMESTAMP';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -1430 THEN
            RAISE;
        END IF;
END;
/

-- NAV notificato su SEND, da usare per l'attualizzazione al posto del numero avviso
-- della pendenza quando l'avviso notificato e' stato sostituito (Issue #912).
BEGIN
    EXECUTE IMMEDIATE 'ALTER TABLE versamenti ADD send_nav VARCHAR2(18 CHAR)';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -1430 THEN
            RAISE;
        END IF;
END;
/

BEGIN
    EXECUTE IMMEDIATE 'ALTER TABLE domini ADD cod_connettore_send VARCHAR2(255 CHAR)';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -1430 THEN
            RAISE;
        END IF;
END;
/

-- Indici a supporto della cursor pagination delle console-api su GET /pendenze
-- e GET /ricevute: sort fisso (data DESC, id DESC) della query keyset. Senza
-- questi indici la paginazione degrada a scan sequenziale su tabelle grandi.
-- Dichiarati qui e non in govpay-console-api: impattano tabelle del core,
-- quindi per la regola di proprieta' delle patch stanno nel core e nel govpay.xsd.
-- Oracle non supporta IF NOT EXISTS su CREATE INDEX: blocco PL/SQL idempotente
-- che ignora ORA-00955 (nome gia' in uso).
BEGIN
    EXECUTE IMMEDIATE 'CREATE INDEX idx_versamenti_data_ult_agg_id ON versamenti (data_ora_ultimo_aggiornamento DESC, id DESC)';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -955 THEN
            RAISE;
        END IF;
END;
/

BEGIN
    EXECUTE IMMEDIATE 'CREATE INDEX idx_rpt_data_msg_ricevuta_id ON rpt (data_msg_ricevuta DESC, id DESC)';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -955 THEN
            RAISE;
        END IF;
END;
/

-- Issue #881 del cruscotto (govpay-console-api#80): preferenze d'uso dell'operatore,
-- JSON opaco che interpreta il solo frontend. Dichiarata qui e non in
-- govpay-console-api perche' operatori e' una tabella del core.
-- Il tipo e' quello che il generatore usa per un xsd:string senza facet, che
-- cambia da dialetto a dialetto: TEXT non esiste su oracle e sqlserver.
-- Oracle non supporta IF NOT EXISTS su ADD: blocco PL/SQL idempotente che
-- ignora ORA-01430 (colonna gia' presente).
BEGIN
    EXECUTE IMMEDIATE 'ALTER TABLE operatori ADD preferenze CLOB';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -1430 THEN
            RAISE;
        END IF;
END;
/

-- govpay-gde-api#43: un evento del Giornale degli Eventi puo' riferirsi alla
-- posizione debitoria complessiva, identificata da cod_documento insieme a
-- cod_applicazione, oltre che alla singola pendenza (cod_versamento_ente).
-- Dichiarata qui e non in govpay-gde-api perche' eventi e' una tabella del core.
-- Blocco PL/SQL che ignora ORA-01430 (colonna gia' presente), come sopra.
BEGIN
    EXECUTE IMMEDIATE 'ALTER TABLE eventi ADD cod_documento VARCHAR2(35 CHAR)';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -1430 THEN
            RAISE;
        END IF;
END;
/

-- Indice per le ricerche degli eventi di una posizione debitoria (filtro
-- codDocumento di govpay-gde-api), come idx_evt_fk_vrs per la singola pendenza.
-- Blocco PL/SQL che ignora ORA-00955 (nome gia' in uso), come sopra.
BEGIN
    EXECUTE IMMEDIATE 'CREATE INDEX idx_evt_documento ON eventi (cod_applicazione, cod_documento)';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -955 THEN
            RAISE;
        END IF;
END;
/


-- Sequence rimaste orfane dalla rimozione dei pagamenti portale: la patch 3.9.2
-- elimina le tabelle pagamenti_portale e pag_port_versamenti ma non le loro
-- sequence, mentre il gov_pay.sql rigenerato non le dichiara piu'. Un'installazione
-- aggiornata se le portava quindi dietro, divergendo da una installata da zero.
-- I drop sono idempotenti perche' su un'installazione nuova quegli oggetti non
-- esistono e la patch deve restare applicabile in entrambi i casi.
-- ORA-02289 e' "sequence does not exist".
BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_pagamenti_portale';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -2289 THEN
            RAISE;
        END IF;
END;
/

BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_pag_port_versamenti';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -2289 THEN
            RAISE;
        END IF;
END;
/

-- Allineamento dei default dei tre booleani fra installazione nuova e aggiornata.
-- Le patch che introducono le colonne non lasciano il default che gov_pay.sql
-- dichiara: esegui_recupero_rt e notifica_inviata sono aggiunte dalla 3.9 senza
-- default, mentre la baseline lo imposta con due MODIFY dopo la CREATE TABLE, e
-- send_abilitato e' aggiunta qui sopra con DEFAULT 0, che serve solo perche' e'
-- NOT NULL su una tabella popolata e che la baseline non ha. La nullability
-- invece converge gia', perche' la 3.9 la imposta dopo l'UPDATE di
-- valorizzazione.
-- MODIFY ... DEFAULT e' la forma di oracle, la stessa usata in gov_pay.sql, e
-- DEFAULT NULL e' il modo di togliere un default; nessuna delle tre tocca il
-- NOT NULL e tutte sono idempotenti.
ALTER TABLE rendicontazioni MODIFY esegui_recupero_rt DEFAULT 1;
ALTER TABLE rendicontazioni MODIFY notifica_inviata DEFAULT 0;
ALTER TABLE versamenti MODIFY send_abilitato DEFAULT NULL;

-- La sonda update-rnd sorvegliava il batch interno di acquisizione dei flussi di
-- rendicontazione, eliminato con la procedura SOAP: nessuno la aggiorna piu', e
-- su un'installazione nuova non viene piu' creata. Senza questa DELETE
-- un'installazione aggiornata se la porterebbe dietro, ferma all'ultimo
-- aggiornamento e segnalata in errore dal cruscotto.
DELETE FROM sonde WHERE nome = 'update-rnd';

COMMIT;

-- Data di pubblicazione della pendenza: fino a quella data l'avviso non esiste per pagoPA
-- e non viene inviato all'ACA (Issue #914). Esposta anche nella vista v_versamenti, che espone
-- anche le colonne send_* per gli elenchi delle pendenze.
BEGIN
    EXECUTE IMMEDIATE 'ALTER TABLE versamenti ADD data_pubblicazione TIMESTAMP';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -1430 THEN
            RAISE;
        END IF;
END;
/

CREATE OR REPLACE VIEW v_versamenti AS
SELECT versamenti.id,
    versamenti.cod_versamento_ente,
    versamenti.nome,
    versamenti.importo_totale,
    versamenti.stato_versamento,
    versamenti.descrizione_stato,
    versamenti.aggiornabile,
    versamenti.tassonomia,
    versamenti.tassonomia_avviso,
    versamenti.data_creazione,
    versamenti.data_validita,
    versamenti.data_scadenza,
    versamenti.data_ora_ultimo_aggiornamento,
    versamenti.causale_versamento,
    versamenti.debitore_identificativo,
    versamenti.debitore_tipo,
    versamenti.debitore_anagrafica,
    versamenti.debitore_indirizzo,
    versamenti.debitore_civico,
    versamenti.debitore_cap,
    versamenti.debitore_localita,
    versamenti.debitore_provincia,
    versamenti.debitore_nazione,
    versamenti.debitore_email,
    versamenti.debitore_telefono,
    versamenti.debitore_cellulare,
    versamenti.debitore_fax,
    versamenti.cod_lotto,
    versamenti.cod_versamento_lotto,
    versamenti.cod_anno_tributario,
    versamenti.cod_bundlekey,
    versamenti.dati_allegati,
    versamenti.incasso,
    versamenti.anomalie,
    versamenti.iuv_versamento,
    versamenti.numero_avviso,
    versamenti.ack,
    versamenti.anomalo,
    versamenti.direzione,
    versamenti.divisione,
    versamenti.id_sessione,
    versamenti.importo_pagato,
    versamenti.data_pagamento,
    versamenti.importo_incassato,
    versamenti.stato_pagamento,
    versamenti.iuv_pagamento,
    versamenti.src_debitore_identificativo,
    versamenti.src_iuv,
    versamenti.cod_rata,
    versamenti.tipo,
    versamenti.data_notifica_avviso,
    versamenti.avviso_notificato,
    versamenti.avv_mail_data_prom_scadenza,
    versamenti.avv_mail_prom_scad_notificato,
    versamenti.avv_app_io_data_prom_scadenza,
    versamenti.avv_app_io_prom_scad_notificat,
    versamenti.id_applicazione,
    versamenti.id_dominio,
    versamenti.id_uo,
    versamenti.id_tipo_versamento,
    versamenti.id_tipo_versamento_dominio,
    versamenti.id_documento,
    versamenti.proprieta,
    versamenti.data_ultima_modifica_aca,
    versamenti.data_ultima_comunicazione_aca,
    documenti.cod_documento,
    documenti.descrizione AS doc_descrizione,
    versamenti.data_pubblicazione,
    versamenti.send_abilitato,
    versamenti.send_importo_totale,
    versamenti.send_data_aggiornamento,
    versamenti.send_nav
    FROM versamenti LEFT JOIN documenti ON versamenti.id_documento = documenti.id;

-- Causale dei versamenti in chiaro (#929). Fino alla 3.9 versamenti.causale_versamento
-- e' codificata: '01 ' seguito dal testo in base64 (UTF-8); i formati '02' (spezzoni)
-- e '03' (spezzoni con importo) non dovrebbero esistere. Dalla 3.10 la colonna
-- contiene il testo in chiaro. Prima della patch si puo' lanciare
-- utility/censimento-causale-versamento.sql per sapere cosa verra' convertito.
-- Si convertono solo i valori nel formato atteso: un base64 non valido resta com'e'
-- ed e' contato nel riepilogo. I byte che non sono UTF-8 valido, e i caratteri che il
-- set del database non ha, diventano un carattere sostitutivo. Le righe convertite
-- non hanno piu' il prefisso, quindi la patch si puo' rieseguire, anche dopo
-- un'interruzione: riparte dalle righe ancora codificate. Non cambia nessun'altra
-- colonna: data_ora_ultimo_aggiornamento e le date ACA restano come sono.

-- Formato 01, a blocchi di id con un commit per blocco: transazioni piccole, undo
-- contenuto e lock brevi anche su tabelle grandi.
DECLARE
    c_blocco CONSTANT NUMBER := 20000;
    v_da NUMBER;
    v_max NUMBER;
BEGIN
    SELECT MIN(id), MAX(id) INTO v_da, v_max FROM versamenti;
    WHILE v_da <= v_max LOOP
        UPDATE versamenti
           SET causale_versamento = UTL_I18N.RAW_TO_CHAR(UTL_ENCODE.BASE64_DECODE(UTL_RAW.CAST_TO_RAW(SUBSTR(causale_versamento, 4))), 'AL32UTF8')
         WHERE id BETWEEN v_da AND v_da + c_blocco - 1
           AND SUBSTR(causale_versamento, 1, 3) = '01 '
           AND REGEXP_LIKE(SUBSTR(causale_versamento, 4), '^[A-Za-z0-9+/]+={0,2}$')
           AND MOD(LENGTH(SUBSTR(causale_versamento, 4)), 4) = 0;
        COMMIT;
        v_da := v_da + c_blocco;
    END LOOP;
END;
/

-- Formati 02 e 03: gli spezzoni in base64 sono separati da uno spazio. Si uniscono
-- con '; ' come faceva Versamento.toString(); nel formato 03 ogni spezzone e'
-- seguito dal suo importo e diventa 'importo: spezzone'. Una riga con uno spezzone
-- non valido, o nel formato 03 con un numero dispari di elementi, resta com'e'.
DECLARE
    v_n NUMBER;
    v_i NUMBER;
    v_pezzo VARCHAR2(1024);
    v_importo VARCHAR2(1024);
    v_parte VARCHAR2(4000);
    v_testo VARCHAR2(4000);
    v_valida BOOLEAN;
    FUNCTION decodifica(p_pezzo VARCHAR2) RETURN VARCHAR2 IS
    BEGIN
        RETURN UTL_I18N.RAW_TO_CHAR(UTL_ENCODE.BASE64_DECODE(UTL_RAW.CAST_TO_RAW(p_pezzo)), 'AL32UTF8');
    END;
    FUNCTION valido(p_pezzo VARCHAR2) RETURN BOOLEAN IS
    BEGIN
        RETURN REGEXP_LIKE(p_pezzo, '^[A-Za-z0-9+/]+={0,2}$') AND MOD(LENGTH(p_pezzo), 4) = 0;
    END;
BEGIN
    FOR r IN (SELECT id, causale_versamento FROM versamenti
               WHERE SUBSTR(causale_versamento, 1, 3) IN ('02 ', '03 ')) LOOP
        v_n := REGEXP_COUNT(SUBSTR(r.causale_versamento, 4), '[^ ]+');
        v_valida := NOT (SUBSTR(r.causale_versamento, 1, 2) = '03' AND MOD(v_n, 2) <> 0);
        v_testo := NULL;
        v_i := 1;
        WHILE v_valida AND v_i <= v_n LOOP
            v_pezzo := REGEXP_SUBSTR(SUBSTR(r.causale_versamento, 4), '[^ ]+', 1, v_i);
            IF NOT valido(v_pezzo) THEN
                v_valida := FALSE;
            ELSE
                v_parte := decodifica(v_pezzo);
                IF SUBSTR(r.causale_versamento, 1, 2) = '03' THEN
                    v_importo := REGEXP_SUBSTR(SUBSTR(r.causale_versamento, 4), '[^ ]+', 1, v_i + 1);
                    IF NOT valido(v_importo) THEN
                        v_valida := FALSE;
                    ELSE
                        v_parte := decodifica(v_importo) || ': ' || v_parte;
                    END IF;
                    v_i := v_i + 2;
                ELSE
                    v_i := v_i + 1;
                END IF;
                v_testo := CASE WHEN v_testo IS NULL THEN v_parte ELSE SUBSTR(v_testo || '; ' || v_parte, 1, 4000) END;
            END IF;
        END LOOP;
        IF v_valida THEN
            UPDATE versamenti SET causale_versamento = SUBSTR(v_testo, 1, 1024) WHERE id = r.id;
        END IF;
    END LOOP;
    COMMIT;
END;
/

-- Riepilogo: righe ancora con un prefisso di codifica, da controllare con
-- utility/censimento-causale-versamento.sql.
SELECT 'causale_versamento: ' || COUNT(*) || ' righe ancora nel formato ' || SUBSTR(causale_versamento, 1, 2) AS riepilogo
  FROM versamenti
 WHERE SUBSTR(causale_versamento, 1, 3) IN ('01 ', '02 ', '03 ')
 GROUP BY SUBSTR(causale_versamento, 1, 2)
 ORDER BY SUBSTR(causale_versamento, 1, 2);
