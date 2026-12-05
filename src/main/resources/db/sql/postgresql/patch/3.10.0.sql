-- 3.10.0

-- Rimozione connettore FTP dall'intermediario: eliminazione dei connettori
-- FTP censiti nella tabella connettori e drop della colonna cod_connettore_ftp
-- dalla tabella intermediari.
-- La DELETE va eseguita solo se la colonna c'e' ancora: riapplicando la patch a
-- un'installazione gia' alla 3.10 la colonna e' stata eliminata poco sotto, e la
-- sottoquery fallirebbe. Lo statement e' dinamico perche' altrimenti il
-- riferimento alla colonna assente sarebbe un errore di compilazione, che la
-- guardia non eviterebbe.
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM information_schema.columns
                WHERE table_schema = current_schema()
                  AND table_name = 'intermediari'
                  AND column_name = 'cod_connettore_ftp') THEN
        EXECUTE 'DELETE FROM connettori WHERE cod_connettore IN (SELECT cod_connettore_ftp FROM intermediari WHERE cod_connettore_ftp IS NOT NULL)';
    END IF;
END $$;

ALTER TABLE intermediari DROP COLUMN IF EXISTS cod_connettore_ftp;

-- Tracciamento dell'IP del richiedente sull'audit trail.
ALTER TABLE gp_audit ADD COLUMN IF NOT EXISTS ip_richiedente VARCHAR(45);

-- Integrazione a SEND: attualizzazione dell'importo della pendenza
-- con le spese di notifica sostenute tramite SEND.
ALTER TABLE versamenti ADD COLUMN IF NOT EXISTS send_abilitato BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE versamenti ADD COLUMN IF NOT EXISTS send_importo_totale DOUBLE PRECISION;
ALTER TABLE versamenti ADD COLUMN IF NOT EXISTS send_data_aggiornamento TIMESTAMP;
-- NAV notificato su SEND, da usare per l'attualizzazione al posto del numero avviso
-- della pendenza quando l'avviso notificato e' stato sostituito (Issue #912).
ALTER TABLE versamenti ADD COLUMN IF NOT EXISTS send_nav VARCHAR(18);

ALTER TABLE domini ADD COLUMN IF NOT EXISTS cod_connettore_send VARCHAR(255);

-- Indici a supporto della cursor pagination delle console-api su GET /pendenze
-- e GET /ricevute: sort fisso (data DESC, id DESC) della query keyset. Senza
-- questi indici la paginazione degrada a scan sequenziale su tabelle grandi.
-- Dichiarati qui e non in govpay-console-api: impattano tabelle del core,
-- quindi per la regola di proprieta' delle patch stanno nel core e nel govpay.xsd.
CREATE INDEX IF NOT EXISTS idx_versamenti_data_ult_agg_id
    ON versamenti (data_ora_ultimo_aggiornamento DESC, id DESC);

CREATE INDEX IF NOT EXISTS idx_rpt_data_msg_ricevuta_id
    ON rpt (data_msg_ricevuta DESC, id DESC);

-- Issue #881 del cruscotto (govpay-console-api#80): preferenze d'uso dell'operatore,
-- JSON opaco che interpreta il solo frontend. Dichiarata qui e non in
-- govpay-console-api perche' operatori e' una tabella del core.
-- Il tipo e' quello che il generatore usa per un xsd:string senza facet, che
-- cambia da dialetto a dialetto: TEXT non esiste su oracle e sqlserver.
ALTER TABLE operatori ADD COLUMN IF NOT EXISTS preferenze TEXT;

-- govpay-gde-api#43: un evento del Giornale degli Eventi puo' riferirsi alla
-- posizione debitoria complessiva, identificata da cod_documento insieme a
-- cod_applicazione, oltre che alla singola pendenza (cod_versamento_ente).
-- Dichiarata qui e non in govpay-gde-api perche' eventi e' una tabella del core.
ALTER TABLE eventi ADD COLUMN IF NOT EXISTS cod_documento VARCHAR(35);

-- Indice per le ricerche degli eventi di una posizione debitoria (filtro
-- codDocumento di govpay-gde-api), come idx_evt_fk_vrs per la singola pendenza.
CREATE INDEX IF NOT EXISTS idx_evt_documento ON eventi (cod_applicazione, cod_documento);

-- Sequence rimaste orfane dalla rimozione dei pagamenti portale: la patch 3.9.2
-- elimina le tabelle pagamenti_portale e pag_port_versamenti ma non le loro
-- sequence, mentre il gov_pay.sql rigenerato non le dichiara piu'. Un'installazione
-- aggiornata se le portava quindi dietro, divergendo da una installata da zero.
-- I drop sono idempotenti perche' su un'installazione nuova quegli oggetti non
-- esistono e la patch deve restare applicabile in entrambi i casi.
DROP SEQUENCE IF EXISTS seq_pagamenti_portale;
DROP SEQUENCE IF EXISTS seq_pag_port_versamenti;

-- Allineamento dei default dei tre booleani fra installazione nuova e aggiornata.
-- Le patch che introducono le colonne non lasciano il default che gov_pay.sql
-- dichiara: esegui_recupero_rt e notifica_inviata sono aggiunte dalla 3.9 senza
-- default, e send_abilitato e' aggiunta qui sopra con DEFAULT false, che serve
-- solo perche' la colonna e' NOT NULL su una tabella popolata e che la baseline
-- non ha. La nullability invece converge gia', perche' la 3.9 la imposta dopo
-- l'UPDATE di valorizzazione.
-- I tre statement sono idempotenti di per se' e su un'installazione nuova non
-- cambiano nulla: portano il default al valore che avrebbe comunque.
ALTER TABLE rendicontazioni ALTER COLUMN esegui_recupero_rt SET DEFAULT true;
ALTER TABLE rendicontazioni ALTER COLUMN notifica_inviata SET DEFAULT false;
ALTER TABLE versamenti ALTER COLUMN send_abilitato DROP DEFAULT;

-- La sonda update-rnd sorvegliava il batch interno di acquisizione dei flussi di
-- rendicontazione, eliminato con la procedura SOAP: nessuno la aggiorna piu', e
-- su un'installazione nuova non viene piu' creata. Senza questa DELETE
-- un'installazione aggiornata se la porterebbe dietro, ferma all'ultimo
-- aggiornamento e segnalata in errore dal cruscotto.
DELETE FROM sonde WHERE nome = 'update-rnd';

-- Data di pubblicazione della pendenza: fino a quella data l'avviso non esiste per pagoPA
-- e non viene inviato all'ACA (Issue #914). Esposta anche nella vista v_versamenti, che espone
-- anche le colonne send_* per gli elenchi delle pendenze.
ALTER TABLE versamenti ADD COLUMN IF NOT EXISTS data_pubblicazione TIMESTAMP;

DROP VIEW IF EXISTS v_versamenti;
CREATE VIEW v_versamenti AS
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
    versamenti.proprieta,
    versamenti.data_ultima_modifica_aca,
    versamenti.data_ultima_comunicazione_aca,
    versamenti.id_documento,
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
-- Si convertono solo i valori nel formato atteso: un base64 non valido o un testo
-- che non e' UTF-8 resta com'e' ed e' contato nel riepilogo. Le righe convertite non
-- hanno piu' il prefisso, quindi la patch si puo' rieseguire, anche dopo
-- un'interruzione: riparte dalle righe ancora codificate. Non cambia nessun'altra
-- colonna: data_ora_ultimo_aggiornamento e le date ACA restano come sono.
-- Il blocco usa COMMIT: la patch non va eseguita in un'unica transazione (psql -1).

-- Formato 01, a blocchi di id con un commit per blocco: transazioni piccole e lock
-- brevi anche su tabelle grandi. La decodifica e' fatta in SQL; se in un blocco c'e'
-- un testo che non e' UTF-8 valido, quel blocco si converte una riga alla volta e la
-- riga che non si decodifica resta com'e'.
DO $$
DECLARE
    c_blocco CONSTANT BIGINT := 20000;
    v_da BIGINT;
    v_max BIGINT;
    r RECORD;
BEGIN
    SELECT MIN(id), MAX(id) INTO v_da, v_max FROM versamenti;
    WHILE v_da <= v_max LOOP
        BEGIN
            UPDATE versamenti
               SET causale_versamento = convert_from(decode(SUBSTR(causale_versamento, 4), 'base64'), 'UTF8')
             WHERE id BETWEEN v_da AND v_da + c_blocco - 1
               AND SUBSTR(causale_versamento, 1, 3) = '01 '
               AND SUBSTR(causale_versamento, 4) ~ '^[A-Za-z0-9+/]+={0,2}$'
               AND CHAR_LENGTH(SUBSTR(causale_versamento, 4)) % 4 = 0;
        EXCEPTION WHEN OTHERS THEN
            FOR r IN SELECT id FROM versamenti
                      WHERE id BETWEEN v_da AND v_da + c_blocco - 1
                        AND SUBSTR(causale_versamento, 1, 3) = '01 '
                        AND SUBSTR(causale_versamento, 4) ~ '^[A-Za-z0-9+/]+={0,2}$'
                        AND CHAR_LENGTH(SUBSTR(causale_versamento, 4)) % 4 = 0 LOOP
                BEGIN
                    UPDATE versamenti
                       SET causale_versamento = convert_from(decode(SUBSTR(causale_versamento, 4), 'base64'), 'UTF8')
                     WHERE id = r.id;
                EXCEPTION WHEN OTHERS THEN
                    NULL;
                END;
            END LOOP;
        END;
        COMMIT;
        v_da := v_da + c_blocco;
    END LOOP;
END $$;

-- Formati 02 e 03: gli spezzoni in base64 sono separati da uno spazio. Si uniscono
-- con '; ' come faceva Versamento.toString(); nel formato 03 ogni spezzone e'
-- seguito dal suo importo e diventa 'importo: spezzone'. Una riga con uno spezzone
-- non decodificabile, o nel formato 03 con un numero dispari di elementi, resta
-- com'e'.
DO $$
DECLARE
    r RECORD;
    v_pezzi TEXT[];
    v_testo TEXT;
    v_parte TEXT;
    i INT;
BEGIN
    FOR r IN SELECT id, causale_versamento FROM versamenti
              WHERE SUBSTR(causale_versamento, 1, 3) IN ('02 ', '03 ') LOOP
        BEGIN
            v_pezzi := regexp_split_to_array(SUBSTR(r.causale_versamento, 4), ' ');
            IF SUBSTR(r.causale_versamento, 1, 2) = '03' AND array_length(v_pezzi, 1) % 2 <> 0 THEN
                CONTINUE;
            END IF;
            v_testo := NULL;
            i := 1;
            WHILE i <= array_length(v_pezzi, 1) LOOP
                IF v_pezzi[i] !~ '^[A-Za-z0-9+/]+={0,2}$' OR CHAR_LENGTH(v_pezzi[i]) % 4 <> 0 THEN
                    RAISE EXCEPTION 'spezzone non valido';
                END IF;
                v_parte := convert_from(decode(v_pezzi[i], 'base64'), 'UTF8');
                IF SUBSTR(r.causale_versamento, 1, 2) = '03' THEN
                    IF v_pezzi[i + 1] !~ '^[A-Za-z0-9+/]+={0,2}$' OR CHAR_LENGTH(v_pezzi[i + 1]) % 4 <> 0 THEN
                        RAISE EXCEPTION 'importo non valido';
                    END IF;
                    v_parte := convert_from(decode(v_pezzi[i + 1], 'base64'), 'UTF8') || ': ' || v_parte;
                    i := i + 2;
                ELSE
                    i := i + 1;
                END IF;
                v_testo := CASE WHEN v_testo IS NULL THEN v_parte ELSE v_testo || '; ' || v_parte END;
            END LOOP;
            UPDATE versamenti SET causale_versamento = SUBSTR(v_testo, 1, 1024) WHERE id = r.id;
        EXCEPTION WHEN OTHERS THEN
            NULL;
        END;
    END LOOP;
END $$;

-- Riepilogo: righe ancora con un prefisso di codifica, da controllare con
-- utility/censimento-causale-versamento.sql.
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN SELECT SUBSTR(causale_versamento, 1, 2) AS formato, COUNT(*) AS n FROM versamenti
              WHERE SUBSTR(causale_versamento, 1, 3) IN ('01 ', '02 ', '03 ')
              GROUP BY SUBSTR(causale_versamento, 1, 2) ORDER BY 1 LOOP
        RAISE NOTICE 'causale_versamento: % righe ancora nel formato %', r.n, r.formato;
    END LOOP;
END $$;
