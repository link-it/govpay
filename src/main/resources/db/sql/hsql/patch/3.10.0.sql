-- 3.10.0

-- Rimozione connettore FTP dall'intermediario: eliminazione dei connettori
-- FTP censiti nella tabella connettori e drop della colonna cod_connettore_ftp
-- dalla tabella intermediari.
-- NB: questa patch NON e' riapplicabile su un'installazione gia' alla 3.10, ed
-- e' l'unico dei cinque dialetti in cui non lo e'. Sugli altri quattro ogni
-- statement ha una guardia; qui non e' possibile, perche' HSQLDB non offre negli
-- script alcuna forma condizionale: IF ... THEN e BEGIN ATOMIC valgono solo
-- dentro una routine, e il corpo di una routine viene compilato al momento della
-- CREATE, quindi fallisce anch'esso sul riferimento a una colonna assente.
-- Provate tutte e tre le forme su HSQLDB 2.7.2 prima di rinunciare.
--
-- In concreto, rieseguendola: la DELETE qui sotto fallisce perche' la colonna
-- cod_connettore_ftp e' stata eliminata poco piu' avanti, e le ALTER TABLE ADD
-- COLUMN e le CREATE INDEX fallirebbero perche' gli oggetti esistono gia'. Se
-- una patch si interrompe a meta' su questo dialetto, il ripristino non e'
-- rieseguirla ma verificare a mano quali statement sono passati.
DELETE FROM connettori WHERE cod_connettore IN (
    SELECT cod_connettore_ftp FROM intermediari WHERE cod_connettore_ftp IS NOT NULL
);

-- IF EXISTS su DROP COLUMN non esiste in HSQLDB, che lo rifiuta con "user lacks
-- privilege or object not found: IF": la patch si fermava anche qui. Resta il
-- DROP nudo, coerente con la nota sopra sulla non riapplicabilita' di questo
-- dialetto; su HSQLDB non c'e' una forma condizionale con cui proteggerlo.
ALTER TABLE intermediari DROP COLUMN cod_connettore_ftp;

-- Tracciamento dell'IP del richiedente sull'audit trail.
ALTER TABLE gp_audit ADD COLUMN ip_richiedente VARCHAR(45);

-- Integrazione a SEND: attualizzazione dell'importo della pendenza
-- con le spese di notifica sostenute tramite SEND.
-- HSQLDB vuole DEFAULT prima di NOT NULL: nell'ordine inverso rifiuta con
-- "unexpected token: DEFAULT" e la patch si fermava qui.
ALTER TABLE versamenti ADD COLUMN send_abilitato BOOLEAN DEFAULT FALSE NOT NULL;
ALTER TABLE versamenti ADD COLUMN send_importo_totale DOUBLE;
ALTER TABLE versamenti ADD COLUMN send_data_aggiornamento TIMESTAMP;
-- NAV notificato su SEND, da usare per l'attualizzazione al posto del numero avviso
-- della pendenza quando l'avviso notificato e' stato sostituito (Issue #912).
ALTER TABLE versamenti ADD COLUMN send_nav VARCHAR(18);

ALTER TABLE domini ADD COLUMN cod_connettore_send VARCHAR(255);

-- Indici a supporto della cursor pagination delle console-api su GET /pendenze
-- e GET /ricevute: sort fisso (data DESC, id DESC) della query keyset. Senza
-- questi indici la paginazione degrada a scan sequenziale su tabelle grandi.
-- Dichiarati qui e non in govpay-console-api: impattano tabelle del core,
-- quindi per la regola di proprieta' delle patch stanno nel core e nel govpay.xsd.
CREATE INDEX idx_versamenti_data_ult_agg_id
    ON versamenti (data_ora_ultimo_aggiornamento DESC, id DESC);

CREATE INDEX idx_rpt_data_msg_ricevuta_id
    ON rpt (data_msg_ricevuta DESC, id DESC);

-- Issue #881 del cruscotto (govpay-console-api#80): preferenze d'uso dell'operatore,
-- JSON opaco che interpreta il solo frontend. Dichiarata qui e non in
-- govpay-console-api perche' operatori e' una tabella del core.
-- Il tipo e' quello che il generatore usa per un xsd:string senza facet, che
-- cambia da dialetto a dialetto: TEXT non esiste su oracle e sqlserver.
ALTER TABLE operatori ADD COLUMN preferenze LONGVARCHAR;

-- govpay-gde-api#43: un evento del Giornale degli Eventi puo' riferirsi alla
-- posizione debitoria complessiva, identificata da cod_documento insieme a
-- cod_applicazione, oltre che alla singola pendenza (cod_versamento_ente).
-- Dichiarata qui e non in govpay-gde-api perche' eventi e' una tabella del core.
ALTER TABLE eventi ADD COLUMN cod_documento VARCHAR(35);

-- Indice per le ricerche degli eventi di una posizione debitoria (filtro
-- codDocumento di govpay-gde-api), come idx_evt_fk_vrs per la singola pendenza.
CREATE INDEX idx_evt_documento ON eventi (cod_applicazione, cod_documento);

-- Sequence rimaste orfane dalla rimozione dei pagamenti portale: la patch 3.9.2
-- elimina le tabelle pagamenti_portale e pag_port_versamenti ma non le loro
-- sequence, mentre il gov_pay.sql rigenerato non le dichiara piu'. Un'installazione
-- aggiornata se le portava quindi dietro, divergendo da una installata da zero.
-- I drop sono idempotenti perche' su un'installazione nuova quegli oggetti non
-- esistono e la patch deve restare applicabile in entrambi i casi.
-- Su questo dialetto la baseline creava anche due tabelle di appoggio per
-- l'inizializzazione delle sequence, che la 3.9.2 non elimina: gli oggetti
-- orfani qui sono quattro, non due.
DROP SEQUENCE IF EXISTS seq_pagamenti_portale;
DROP SEQUENCE IF EXISTS seq_pag_port_versamenti;
DROP TABLE IF EXISTS pagamenti_portale_init_seq;
DROP TABLE IF EXISTS pag_port_versamenti_init_seq;

-- Allineamento dei default dei tre booleani fra installazione nuova e aggiornata.
-- Le patch che introducono le colonne non lasciano il default che gov_pay.sql
-- dichiara: esegui_recupero_rt e notifica_inviata sono aggiunte dalla 3.9 senza
-- default, mentre la baseline lo imposta con due ALTER dopo la CREATE TABLE, e
-- send_abilitato e' aggiunta qui sopra con DEFAULT FALSE, che serve solo perche'
-- e' NOT NULL su una tabella popolata e che la baseline non ha. La nullability
-- invece converge gia', perche' la 3.9 la imposta dopo l'UPDATE di
-- valorizzazione.
-- I tre statement sono nella forma usata da gov_pay.sql e sono idempotenti di
-- per se', che su hsql e' l'unica riapplicabilita' disponibile, non avendo il
-- dialetto alcun costrutto condizionale.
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
ALTER TABLE versamenti ADD COLUMN data_pubblicazione TIMESTAMP;

DROP VIEW v_versamenti IF EXISTS;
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
-- ed e' contato nel riepilogo. Non cambia nessun'altra colonna:
-- data_ora_ultimo_aggiornamento e le date ACA restano come sono.
-- HSQLDB decodifica il base64 ma non converte byte UTF-8 in testo: lo fa la query
-- ricorsiva qui sotto, un carattere per passo, sulla rappresentazione esadecimale
-- dei byte, come nella migrazione al modello v3. Un byte che non puo' aprire un
-- carattere, o una sequenza che non da' un carattere valido, diventa U+FFFD; anche
-- i caratteri oltre U+FFFF, che CHAR() non accetta. Ogni causale e' divisa nei suoi spezzoni (uno solo nel
-- formato 01), che passano da due tabelle di lavoro eliminate in fondo. Nei formati
-- 02 e 03 gli spezzoni si uniscono con '; ' come faceva Versamento.toString(); nel
-- formato 03 ogni spezzone e' seguito dal suo importo e diventa 'importo: spezzone'.
-- Una riga con uno spezzone non valido, o nel formato 03 con un numero dispari di
-- elementi, resta com'e'.
DROP TABLE IF EXISTS gp_causale_pezzi;
DROP TABLE IF EXISTS gp_causale_testi;
CREATE TABLE gp_causale_pezzi
(
	id BIGINT NOT NULL,
	formato VARCHAR(2) NOT NULL,
	pos INT NOT NULL,
	pezzo VARCHAR(1024)
);
CREATE TABLE gp_causale_testi
(
	id BIGINT NOT NULL,
	formato VARCHAR(2) NOT NULL,
	pos INT NOT NULL,
	testo VARCHAR(1024)
);

INSERT INTO gp_causale_pezzi (id, formato, pos, pezzo)
SELECT id, '01', 1, SUBSTRING(causale_versamento, 4)
  FROM versamenti
 WHERE SUBSTRING(causale_versamento, 1, 3) = '01 ';

INSERT INTO gp_causale_pezzi (id, formato, pos, pezzo)
SELECT v.id, SUBSTRING(v.causale_versamento, 1, 2), p.pos, p.pezzo
  FROM versamenti v, UNNEST(REGEXP_SUBSTRING_ARRAY(SUBSTRING(v.causale_versamento, 4), '[^ ]+')) WITH ORDINALITY AS p (pezzo, pos)
 WHERE SUBSTRING(v.causale_versamento, 1, 3) IN ('02 ', '03 ');

INSERT INTO gp_causale_testi (id, formato, pos, testo)
WITH RECURSIVE decodifica (id, formato, pos_pezzo, h, pos, testo) AS (
    SELECT p.id, p.formato, p.pos, LOWER(RAWTOHEX(FROM_BASE64(p.pezzo))), 1, CAST('' AS VARCHAR(1024))
      FROM gp_causale_pezzi p
     WHERE REGEXP_MATCHES(p.pezzo, '[A-Za-z0-9+/]+={0,2}')
       AND MOD(CHAR_LENGTH(p.pezzo), 4) = 0
    UNION ALL
    SELECT id, formato, pos_pezzo, h,
           pos + 2 * CASE WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) < 192 THEN 1
                          WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) >= 240 THEN 4
                          WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) >= 224 THEN 3
                          ELSE 2 END,
           testo || CHAR(CASE WHEN (CASE WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) < 128 THEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1)
                              WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) < 192 THEN 65533
                              WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) >= 240 THEN (((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) - 240) * 262144 + (((POSITION(SUBSTRING(h, pos + 2, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 2 + 1, 1) IN '0123456789abcdef') - 1) - 128) * 4096
                                                    + (((POSITION(SUBSTRING(h, pos + 4, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 4 + 1, 1) IN '0123456789abcdef') - 1) - 128) * 64 + (((POSITION(SUBSTRING(h, pos + 6, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 6 + 1, 1) IN '0123456789abcdef') - 1) - 128)
                              WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) >= 224 THEN (((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) - 224) * 4096 + (((POSITION(SUBSTRING(h, pos + 2, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 2 + 1, 1) IN '0123456789abcdef') - 1) - 128) * 64
                                                    + (((POSITION(SUBSTRING(h, pos + 4, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 4 + 1, 1) IN '0123456789abcdef') - 1) - 128)
                              ELSE (((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) - 192) * 64 + (((POSITION(SUBSTRING(h, pos + 2, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 2 + 1, 1) IN '0123456789abcdef') - 1) - 128) END) BETWEEN 0 AND 55295 OR (CASE WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) < 128 THEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1)
                              WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) < 192 THEN 65533
                              WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) >= 240 THEN (((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) - 240) * 262144 + (((POSITION(SUBSTRING(h, pos + 2, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 2 + 1, 1) IN '0123456789abcdef') - 1) - 128) * 4096
                                                    + (((POSITION(SUBSTRING(h, pos + 4, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 4 + 1, 1) IN '0123456789abcdef') - 1) - 128) * 64 + (((POSITION(SUBSTRING(h, pos + 6, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 6 + 1, 1) IN '0123456789abcdef') - 1) - 128)
                              WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) >= 224 THEN (((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) - 224) * 4096 + (((POSITION(SUBSTRING(h, pos + 2, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 2 + 1, 1) IN '0123456789abcdef') - 1) - 128) * 64
                                                    + (((POSITION(SUBSTRING(h, pos + 4, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 4 + 1, 1) IN '0123456789abcdef') - 1) - 128)
                              ELSE (((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) - 192) * 64 + (((POSITION(SUBSTRING(h, pos + 2, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 2 + 1, 1) IN '0123456789abcdef') - 1) - 128) END) BETWEEN 57344 AND 65535 THEN (CASE WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) < 128 THEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1)
                              WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) < 192 THEN 65533
                              WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) >= 240 THEN (((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) - 240) * 262144 + (((POSITION(SUBSTRING(h, pos + 2, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 2 + 1, 1) IN '0123456789abcdef') - 1) - 128) * 4096
                                                    + (((POSITION(SUBSTRING(h, pos + 4, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 4 + 1, 1) IN '0123456789abcdef') - 1) - 128) * 64 + (((POSITION(SUBSTRING(h, pos + 6, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 6 + 1, 1) IN '0123456789abcdef') - 1) - 128)
                              WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) >= 224 THEN (((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) - 224) * 4096 + (((POSITION(SUBSTRING(h, pos + 2, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 2 + 1, 1) IN '0123456789abcdef') - 1) - 128) * 64
                                                    + (((POSITION(SUBSTRING(h, pos + 4, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 4 + 1, 1) IN '0123456789abcdef') - 1) - 128)
                              ELSE (((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) - 192) * 64 + (((POSITION(SUBSTRING(h, pos + 2, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 2 + 1, 1) IN '0123456789abcdef') - 1) - 128) END) ELSE 65533 END)
      FROM decodifica
     WHERE pos < CHAR_LENGTH(h)
)
SELECT id, formato, pos_pezzo, testo FROM decodifica WHERE pos >= CHAR_LENGTH(h);

UPDATE versamenti
   SET causale_versamento = (SELECT t.testo FROM gp_causale_testi t WHERE t.id = versamenti.id)
 WHERE id IN (SELECT id FROM gp_causale_testi WHERE formato = '01');

UPDATE versamenti
   SET causale_versamento = (SELECT SUBSTRING(GROUP_CONCAT(t.testo ORDER BY t.pos SEPARATOR '; '), 1, 1024)
                               FROM gp_causale_testi t WHERE t.id = versamenti.id)
 WHERE id IN (SELECT p.id FROM gp_causale_pezzi p LEFT JOIN gp_causale_testi t ON t.id = p.id AND t.pos = p.pos
               WHERE p.formato = '02'
               GROUP BY p.id
              HAVING COUNT(t.id) = COUNT(*));

UPDATE versamenti
   SET causale_versamento = (SELECT SUBSTRING(GROUP_CONCAT(i.testo || ': ' || s.testo ORDER BY s.pos SEPARATOR '; '), 1, 1024)
                               FROM gp_causale_testi s JOIN gp_causale_testi i ON i.id = s.id AND i.pos = s.pos + 1
                              WHERE s.id = versamenti.id AND MOD(s.pos, 2) = 1)
 WHERE id IN (SELECT p.id FROM gp_causale_pezzi p LEFT JOIN gp_causale_testi t ON t.id = p.id AND t.pos = p.pos
               WHERE p.formato = '03'
               GROUP BY p.id
              HAVING COUNT(t.id) = COUNT(*) AND MOD(COUNT(*), 2) = 0);

-- SqlTool non conferma da solo le modifiche: senza COMMIT, a fine script le annulla.
COMMIT;

DROP TABLE gp_causale_pezzi;
DROP TABLE gp_causale_testi;

-- Riepilogo: righe ancora con un prefisso di codifica, da controllare con
-- utility/censimento-causale-versamento.sql.
SELECT 'causale_versamento: ' || COUNT(*) || ' righe ancora nel formato ' || formato AS riepilogo
  FROM (SELECT SUBSTRING(causale_versamento, 1, 2) AS formato FROM versamenti
         WHERE SUBSTRING(causale_versamento, 1, 3) IN ('01 ', '02 ', '03 ')) x
 GROUP BY formato
 ORDER BY formato;
