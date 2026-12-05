-- 3.10.0

-- Rimozione connettore FTP dall'intermediario: eliminazione dei connettori
-- FTP censiti nella tabella connettori e drop della colonna cod_connettore_ftp
-- dalla tabella intermediari.
-- La DELETE va eseguita solo se la colonna c'e' ancora: riapplicando la patch a
-- un'installazione gia' alla 3.10 la colonna e' stata eliminata poco sotto, e la
-- sottoquery fallirebbe. Lo statement e' dinamico perche' altrimenti il
-- riferimento alla colonna assente sarebbe un errore di compilazione, che la
-- guardia non eviterebbe.
SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'intermediari'
        AND column_name = 'cod_connettore_ftp') > 0,
    'DELETE FROM connettori WHERE cod_connettore IN (SELECT cod_connettore_ftp FROM (SELECT cod_connettore_ftp FROM intermediari WHERE cod_connettore_ftp IS NOT NULL) t)',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

-- DROP COLUMN IF EXISTS e' un'estensione MariaDB: su MySQL e' un errore di
-- sintassi, quindi qui la patch si fermava senza nemmeno arrivare al resto.
-- Stessa guardia delle altre: condizione su information_schema e statement
-- preparato.
SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'intermediari'
        AND column_name = 'cod_connettore_ftp') > 0,
    'ALTER TABLE intermediari DROP COLUMN cod_connettore_ftp',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

-- Tracciamento dell'IP del richiedente sull'audit trail.
-- MySQL non supporta IF NOT EXISTS sulle colonne ne' un costrutto condizionale
-- negli script: la guardia passa da SET con IF e da uno statement preparato,
-- come per la DELETE qui sopra. 'DO 0' e' il ramo a vuoto.
SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'gp_audit'
        AND column_name = 'ip_richiedente') = 0,
    'ALTER TABLE gp_audit ADD COLUMN ip_richiedente VARCHAR(45) COMMENT ''Indirizzo IP del richiedente della modifica''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

-- Integrazione a SEND: attualizzazione dell'importo della pendenza
-- con le spese di notifica sostenute tramite SEND.
SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'versamenti'
        AND column_name = 'send_abilitato') = 0,
    'ALTER TABLE versamenti ADD COLUMN send_abilitato BOOLEAN NOT NULL DEFAULT false',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'versamenti'
        AND column_name = 'send_importo_totale') = 0,
    'ALTER TABLE versamenti ADD COLUMN send_importo_totale DOUBLE',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'versamenti'
        AND column_name = 'send_data_aggiornamento') = 0,
    'ALTER TABLE versamenti ADD COLUMN send_data_aggiornamento DATETIME',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

-- NAV notificato su SEND, da usare per l'attualizzazione al posto del numero avviso
-- della pendenza quando l'avviso notificato e' stato sostituito (Issue #912).
SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'versamenti'
        AND column_name = 'send_nav') = 0,
    'ALTER TABLE versamenti ADD COLUMN send_nav VARCHAR(18) COMMENT ''NAV notificato su SEND da usare nella attualizzazione al posto del numero avviso della pendenza''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'domini'
        AND column_name = 'cod_connettore_send') = 0,
    'ALTER TABLE domini ADD COLUMN cod_connettore_send VARCHAR(255)',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

-- Indici a supporto della cursor pagination delle console-api su GET /pendenze
-- e GET /ricevute: sort fisso (data DESC, id DESC) della query keyset. Senza
-- questi indici la paginazione degrada a scan sequenziale su tabelle grandi.
-- Dichiarati qui e non in govpay-console-api: impattano tabelle del core,
-- quindi per la regola di proprieta' delle patch stanno nel core e nel govpay.xsd.
-- MySQL non supporta IF NOT EXISTS su CREATE INDEX: stessa guardia, su
-- information_schema.statistics.
SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.statistics
      WHERE table_schema = DATABASE()
        AND table_name = 'versamenti'
        AND index_name = 'idx_versamenti_data_ult_agg_id') = 0,
    'CREATE INDEX idx_versamenti_data_ult_agg_id ON versamenti (data_ora_ultimo_aggiornamento DESC, id DESC)',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.statistics
      WHERE table_schema = DATABASE()
        AND table_name = 'rpt'
        AND index_name = 'idx_rpt_data_msg_ricevuta_id') = 0,
    'CREATE INDEX idx_rpt_data_msg_ricevuta_id ON rpt (data_msg_ricevuta DESC, id DESC)',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

-- Issue #881 del cruscotto (govpay-console-api#80): preferenze d'uso dell'operatore,
-- JSON opaco che interpreta il solo frontend. Dichiarata qui e non in
-- govpay-console-api perche' operatori e' una tabella del core.
-- Il tipo e' quello che il generatore usa per un xsd:string senza facet, che
-- cambia da dialetto a dialetto: TEXT non esiste su oracle e sqlserver.
SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'operatori'
        AND column_name = 'preferenze') = 0,
    'ALTER TABLE operatori ADD COLUMN preferenze LONGTEXT COMMENT ''Preferenze di uso del cruscotto, JSON opaco interpretato dal solo frontend''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

-- govpay-gde-api#43: un evento del Giornale degli Eventi puo' riferirsi alla
-- posizione debitoria complessiva, identificata da cod_documento insieme a
-- cod_applicazione, oltre che alla singola pendenza (cod_versamento_ente).
-- Dichiarata qui e non in govpay-gde-api perche' eventi e' una tabella del core.
SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'eventi'
        AND column_name = 'cod_documento') = 0,
    'ALTER TABLE eventi ADD COLUMN cod_documento VARCHAR(35) COMMENT ''Identificativo della posizione debitoria complessiva nel verticale di competenza''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

-- Indice per le ricerche degli eventi di una posizione debitoria (filtro
-- codDocumento di govpay-gde-api), come idx_evt_fk_vrs per la singola pendenza.
SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.statistics
      WHERE table_schema = DATABASE()
        AND table_name = 'eventi'
        AND index_name = 'idx_evt_documento') = 0,
    'CREATE INDEX idx_evt_documento ON eventi (cod_applicazione, cod_documento)',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

-- Normalizzazione del default di jppa_config.data_ultima_rt.
-- La 3.9 dichiarava la colonna DATETIME(3) DEFAULT 0, che MariaDB memorizza
-- come '0000-00-00 00:00:00.000' e MySQL 8 rifiuta in radice: negli altri
-- quattro dialetti la colonna e' nullable e senza default, e cosi' e' ora anche
-- qui. Senza questo statement un'installazione aggiornata resterebbe con lo
-- zero date, divergendo da una installata da zero, e non sarebbe trasferibile
-- su MySQL 8.
-- La guardia cerca lo zero date nel default, e non l'assenza di default: per una
-- colonna nullable senza default MySQL riporta column_default a NULL, MariaDB la
-- stringa 'NULL', e una guardia su IS NOT NULL scatterebbe a ogni riapplicazione
-- su MariaDB. Il MODIFY sarebbe ripetibile comunque, ma riscriverebbe la tabella
-- ogni volta.
SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'jppa_config'
        AND column_name = 'data_ultima_rt'
        AND column_default LIKE '%0000-00-00%') > 0,
    'ALTER TABLE jppa_config MODIFY COLUMN data_ultima_rt DATETIME(3) COMMENT ''Data ultima RT notificata correttamente''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

-- Allineamento dei default dei tre booleani fra installazione nuova e aggiornata.
-- Le patch che introducono le colonne non lasciano il default che gov_pay.sql
-- dichiara: esegui_recupero_rt e notifica_inviata sono aggiunte dalla 3.9 senza
-- default, e send_abilitato e' aggiunta qui sopra con DEFAULT false, che serve
-- solo perche' la colonna e' NOT NULL su una tabella popolata e che la baseline
-- non ha. La nullability invece converge gia', perche' la 3.9 la imposta dopo
-- l'UPDATE di valorizzazione.
-- Qui non serve la guardia con lo statement preparato usata sopra: ALTER COLUMN
-- con SET DEFAULT e DROP DEFAULT non fallisce se il default e' gia' quello, e le
-- tre colonne esistono sempre a questo punto della patch.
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
SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'versamenti'
        AND column_name = 'data_pubblicazione') = 0,
    'ALTER TABLE versamenti ADD COLUMN data_pubblicazione DATETIME COMMENT ''Data di pubblicazione della pendenza: prima della data non risulta pagabile e non viene inviata ad ACA''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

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
-- ed e' contato nel riepilogo. La validita' del base64 si controlla prima, perche'
-- su MariaDB FROM_BASE64 di un testo non valido e' un errore. Il testo decodificato
-- si converte in latin1, il set di caratteri delle tabelle: i caratteri che latin1
-- non ha diventano '?'. In strict mode MariaDB tratta questa sostituzione come un
-- errore: per le istruzioni della conversione lo strict mode e' disattivato e poi
-- ripristinato. Le righe convertite non hanno piu' il prefisso, quindi la
-- patch si puo' rieseguire. Non cambia nessun'altra colonna:
-- data_ora_ultimo_aggiornamento e le date ACA restano come sono.
-- Le patch MySQL non usano procedure, quindi la conversione e' un solo UPDATE: su
-- tabelle grandi va previsto il tempo necessario e lo spazio di undo e binlog.

SET @gp_sql_mode = @@SESSION.sql_mode;
SET SESSION sql_mode = REPLACE(REPLACE(@@SESSION.sql_mode, 'STRICT_TRANS_TABLES', ''), 'STRICT_ALL_TABLES', '');

-- Formato 01.
UPDATE versamenti
   SET causale_versamento = COALESCE(CONVERT(CONVERT(FROM_BASE64(SUBSTRING(causale_versamento, 4)) USING utf8mb4) USING latin1), causale_versamento)
 WHERE SUBSTRING(causale_versamento, 1, 3) = '01 '
   AND SUBSTRING(causale_versamento, 4) REGEXP '^[A-Za-z0-9+/]+={0,2}$'
   AND MOD(LENGTH(SUBSTRING(causale_versamento, 4)), 4) = 0;

-- Formati 02 e 03: gli spezzoni in base64 sono separati da uno spazio. Si uniscono
-- con '; ' come faceva Versamento.toString(); nel formato 03 ogni spezzone e'
-- seguito dal suo importo e diventa 'importo: spezzone'. Una riga con uno spezzone
-- non valido, o nel formato 03 con un numero dispari di elementi, resta com'e'.
-- Gli spezzoni passano da una tabella di lavoro, eliminata in fondo.
DROP TABLE IF EXISTS gp_causale_pezzi;
CREATE TABLE gp_causale_pezzi
(
	id BIGINT NOT NULL,
	formato VARCHAR(2) NOT NULL,
	pos INT NOT NULL,
	pezzo VARCHAR(1024),
	testo VARCHAR(1024)
)ENGINE INNODB CHARACTER SET latin1 COLLATE latin1_general_cs;

INSERT INTO gp_causale_pezzi (id, formato, pos, pezzo)
SELECT v.id, SUBSTRING(v.causale_versamento, 1, 2), n.n,
       SUBSTRING_INDEX(SUBSTRING_INDEX(SUBSTRING(v.causale_versamento, 4), ' ', n.n), ' ', -1)
  FROM versamenti v
  JOIN (SELECT c.d * 100 + b.d * 10 + a.d + 1 AS n
          FROM (SELECT 0 AS d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
                UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) a,
               (SELECT 0 AS d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
                UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) b,
               (SELECT 0 AS d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
                UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) c) n
    ON n.n <= 1 + LENGTH(SUBSTRING(v.causale_versamento, 4)) - LENGTH(REPLACE(SUBSTRING(v.causale_versamento, 4), ' ', ''))
 WHERE SUBSTRING(v.causale_versamento, 1, 3) IN ('02 ', '03 ');

UPDATE gp_causale_pezzi
   SET testo = CONVERT(CONVERT(FROM_BASE64(pezzo) USING utf8mb4) USING latin1)
 WHERE pezzo REGEXP '^[A-Za-z0-9+/]+={0,2}$'
   AND MOD(LENGTH(pezzo), 4) = 0;

UPDATE versamenti v
  JOIN (SELECT id, GROUP_CONCAT(testo ORDER BY pos SEPARATOR '; ') AS testo
          FROM gp_causale_pezzi
         WHERE formato = '02'
         GROUP BY id
        HAVING COUNT(testo) = COUNT(*)) p ON p.id = v.id
   SET v.causale_versamento = SUBSTRING(p.testo, 1, 1024);

UPDATE versamenti v
  JOIN (SELECT s.id, GROUP_CONCAT(CONCAT(i.testo, ': ', s.testo) ORDER BY s.pos SEPARATOR '; ') AS testo
          FROM gp_causale_pezzi s
          JOIN gp_causale_pezzi i ON i.id = s.id AND i.pos = s.pos + 1
         WHERE s.formato = '03' AND MOD(s.pos, 2) = 1
           AND NOT EXISTS (SELECT 1 FROM gp_causale_pezzi x WHERE x.id = s.id AND x.testo IS NULL)
           AND (SELECT MOD(COUNT(*), 2) FROM gp_causale_pezzi x WHERE x.id = s.id) = 0
         GROUP BY s.id) p ON p.id = v.id
   SET v.causale_versamento = SUBSTRING(p.testo, 1, 1024);

DROP TABLE gp_causale_pezzi;

SET SESSION sql_mode = @gp_sql_mode;

-- Riepilogo: righe ancora con un prefisso di codifica, da controllare con
-- utility/censimento-causale-versamento.sql.
SELECT CONCAT('causale_versamento: ', COUNT(*), ' righe ancora nel formato ', formato) AS riepilogo
  FROM (SELECT SUBSTRING(causale_versamento, 1, 2) AS formato FROM versamenti
         WHERE SUBSTRING(causale_versamento, 1, 3) IN ('01 ', '02 ', '03 ')) x
 GROUP BY formato
 ORDER BY formato;
