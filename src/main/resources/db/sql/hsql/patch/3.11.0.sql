-- 3.11.0

-- Issue #901: modello v3 delle posizioni debitorie di govpay-common-pendenze.
-- Nuove colonne su documenti e versamenti, nuove tabelle debitori, pd_debitori
-- e opzioni_pagamento (govpay-common-pendenze#26: ogni debitore della posizione
-- ha le proprie opzioni di pagamento). Le colonne NOT NULL mantengono il DEFAULT
-- anche dopo la patch, come in gov_pay.sql: il core v2 continua a inserire righe
-- in documenti e versamenti senza conoscerle.
-- A differenza della 3.10.0 questa patch e' riapplicabile: HSQLDB non ha
-- costrutti condizionali negli script, ma accetta IF NOT EXISTS su CREATE
-- SEQUENCE, CREATE TABLE, CREATE INDEX, ADD COLUMN e ADD CONSTRAINT, e tutti gli
-- statement qui sotto lo usano, o sono idempotenti di per se'. Verificato su
-- HSQLDB 2.7.2 e 2.7.3.

-- documenti.descrizione da 255 a 1024 caratteri, come causale_versamento:
-- govpay-common-pendenze vi riporta la causale intera dei versamenti migrati
-- senza documento.
-- HSQLDB cambia il tipo anche sotto una vista, ma la vista resta con la
-- lunghezza di prima: v_versamenti va ricreata, con la stessa definizione di
-- gov_pay.sql.
DROP VIEW IF EXISTS v_versamenti;
ALTER TABLE documenti ALTER COLUMN descrizione SET DATA TYPE VARCHAR(1024);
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

-- Colonne della posizione debitoria. id_unita_operativa non ha FK verso uo,
-- come nella libreria. HSQLDB vuole DEFAULT prima di NOT NULL.
ALTER TABLE documenti ADD COLUMN IF NOT EXISTS id_unita_operativa BIGINT;
ALTER TABLE documenti ADD COLUMN IF NOT EXISTS data_pubblicazione DATE;
ALTER TABLE documenti ADD COLUMN IF NOT EXISTS data_ultima_modifica_aca TIMESTAMP;
ALTER TABLE documenti ADD COLUMN IF NOT EXISTS data_ultima_comunicazione_aca TIMESTAMP;
ALTER TABLE documenti ADD COLUMN IF NOT EXISTS data_creazione TIMESTAMP DEFAULT TIMESTAMP '1970-01-01 00:00:00' NOT NULL;
ALTER TABLE documenti ADD COLUMN IF NOT EXISTS data_ultimo_aggiornamento TIMESTAMP DEFAULT TIMESTAMP '1970-01-01 00:00:00' NOT NULL;
ALTER TABLE documenti ADD COLUMN IF NOT EXISTS versione BIGINT DEFAULT 0 NOT NULL;
-- link-it/govpay-common-pendenze#14: posizione debitoria anomala. anomalo e
-- descrizione_stato sono gli analoghi di versamenti.anomalo e
-- versamenti.descrizione_stato a livello di posizione; il DEFAULT copre gli
-- inserimenti del core, che non conosce le colonne.
ALTER TABLE documenti ADD COLUMN IF NOT EXISTS anomalo BOOLEAN DEFAULT false NOT NULL;
ALTER TABLE documenti ADD COLUMN IF NOT EXISTS descrizione_stato VARCHAR(255);
-- data_creazione e data_ultimo_aggiornamento nascono con il valore 1970-01-01 sulle
-- righe esistenti: la migrazione dei dati in coda sostituisce solo quello, con le
-- date dei versamenti. Il DEFAULT diventa poi CURRENT_TIMESTAMP, come in
-- gov_pay.sql, per i documenti che il core v2 crea dopo l'aggiornamento.
ALTER TABLE documenti ALTER COLUMN data_creazione SET DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE documenti ALTER COLUMN data_ultimo_aggiornamento SET DEFAULT CURRENT_TIMESTAMP;

CREATE INDEX IF NOT EXISTS idx_doc_app_data_creaz ON documenti (id_applicazione,data_creazione,id);

-- Debitori della posizione debitoria (govpay-common-pendenze#26): in debitori
-- l'anagrafica, una riga per ogni legame con una posizione; in pd_debitori il
-- legame, con l'ordine del debitore nella posizione e la data della sua
-- rimozione logica. Le opzioni di pagamento appartengono al debitore.
CREATE SEQUENCE IF NOT EXISTS seq_debitori AS BIGINT START WITH 1 INCREMENT BY 1 ;

CREATE TABLE IF NOT EXISTS debitori
(
	tipo VARCHAR(1) NOT NULL,
	identificativo VARCHAR(35) NOT NULL,
	anagrafica VARCHAR(70),
	indirizzo VARCHAR(70),
	civico VARCHAR(16),
	cap VARCHAR(16),
	localita VARCHAR(35),
	provincia VARCHAR(35),
	nazione VARCHAR(2),
	email VARCHAR(256),
	cellulare VARCHAR(35),
	-- fk/pk columns
	id BIGINT GENERATED BY DEFAULT AS SEQUENCE seq_debitori,
	-- fk/pk keys constraints
	CONSTRAINT pk_debitori PRIMARY KEY (id)
);

CREATE INDEX IF NOT EXISTS idx_deb_identificativo ON debitori (identificativo);
CREATE TABLE IF NOT EXISTS debitori_init_seq (id BIGINT);
INSERT INTO debitori_init_seq
    SELECT NEXT VALUE FOR seq_debitori FROM (VALUES(0))
     WHERE NOT EXISTS (SELECT 1 FROM debitori_init_seq);

CREATE SEQUENCE IF NOT EXISTS seq_pd_debitori AS BIGINT START WITH 1 INCREMENT BY 1 ;

CREATE TABLE IF NOT EXISTS pd_debitori
(
	posizione INT NOT NULL,
	data_rimozione TIMESTAMP,
	-- fk/pk columns
	id BIGINT GENERATED BY DEFAULT AS SEQUENCE seq_pd_debitori,
	id_documento BIGINT NOT NULL,
	id_debitore BIGINT NOT NULL,
	-- unique constraints
	CONSTRAINT unique_pd_debitori_1 UNIQUE (id_documento,id_debitore),
	-- fk/pk keys constraints
	CONSTRAINT fk_pdd_id_documento FOREIGN KEY (id_documento) REFERENCES documenti(id),
	CONSTRAINT fk_pdd_id_debitore FOREIGN KEY (id_debitore) REFERENCES debitori(id),
	CONSTRAINT pk_pd_debitori PRIMARY KEY (id)
);

CREATE INDEX IF NOT EXISTS idx_pdd_id_debitore ON pd_debitori (id_debitore);
CREATE TABLE IF NOT EXISTS pd_debitori_init_seq (id BIGINT);
INSERT INTO pd_debitori_init_seq
    SELECT NEXT VALUE FOR seq_pd_debitori FROM (VALUES(0))
     WHERE NOT EXISTS (SELECT 1 FROM pd_debitori_init_seq);

-- Opzioni di pagamento dei debitori della posizione debitoria.
CREATE SEQUENCE IF NOT EXISTS seq_opzioni_pagamento AS BIGINT START WITH 1 INCREMENT BY 1 ;

CREATE TABLE IF NOT EXISTS opzioni_pagamento
(
	id_opzione_pagamento BINARY(16) NOT NULL,
	tipologia VARCHAR(35) NOT NULL,
	giorni INT,
	stato VARCHAR(35) NOT NULL,
	data_inizio_validita DATE,
	data_scadenza DATE,
	data_creazione TIMESTAMP NOT NULL,
	data_ultimo_aggiornamento TIMESTAMP NOT NULL,
	versione BIGINT NOT NULL,
	-- fk/pk columns
	id BIGINT GENERATED BY DEFAULT AS SEQUENCE seq_opzioni_pagamento,
	id_pd_debitore BIGINT NOT NULL,
	-- unique constraints
	CONSTRAINT unique_opzioni_pagamento_1 UNIQUE (id_opzione_pagamento),
	-- fk/pk keys constraints
	CONSTRAINT fk_opz_id_pd_debitore FOREIGN KEY (id_pd_debitore) REFERENCES pd_debitori(id),
	CONSTRAINT pk_opzioni_pagamento PRIMARY KEY (id)
);

CREATE INDEX IF NOT EXISTS idx_opz_id_pd_debitore ON opzioni_pagamento (id_pd_debitore);
CREATE TABLE IF NOT EXISTS opzioni_pagamento_init_seq (id BIGINT);
INSERT INTO opzioni_pagamento_init_seq
    SELECT NEXT VALUE FOR seq_opzioni_pagamento FROM (VALUES(0))
     WHERE NOT EXISTS (SELECT 1 FROM opzioni_pagamento_init_seq);

-- Collegamento della pendenza all'opzione di pagamento. Le righe create dalle
-- API v2 restano senza opzione, con numero_rata al valore di DEFAULT.
ALTER TABLE versamenti ADD COLUMN IF NOT EXISTS numero_rata INT DEFAULT -1 NOT NULL;
ALTER TABLE versamenti ADD COLUMN IF NOT EXISTS id_opzione_pagamento BIGINT;
ALTER TABLE versamenti ADD CONSTRAINT IF NOT EXISTS fk_vrs_id_opzione_pagamento
    FOREIGN KEY (id_opzione_pagamento) REFERENCES opzioni_pagamento(id);

CREATE INDEX IF NOT EXISTS idx_vrs_id_opz_pagamento ON versamenti (id_opzione_pagamento);


-- govpay-pafornode-api#6: la riga rpt nasce solo all'arrivo della ricevuta,
-- anche per uno IUV che GovPay non conosce (stazione in broadcast). In quel
-- caso id_versamento resta NULL e id_applicazione riporta l'applicazione
-- ricavata dal dominio; per le ricevute con pendenza resta NULL.
-- Nessuna FK su rpt, come per id_versamento: gov_pay.sql le toglie per le
-- prestazioni.
ALTER TABLE rpt ALTER COLUMN id_versamento SET NULL;
ALTER TABLE rpt ADD COLUMN IF NOT EXISTS id_applicazione BIGINT;


-- govpay-pendenze-api#13: l'ente consente il pagamento degli avvisi dal proprio
-- sito. govpay-pendenze-api lo riporta nella stampa degli avvisi, con la frase
-- "oppure sul sito di <ente>" della specifica pagoPA. Gli enti esistenti hanno
-- false, la variante senza sito, finche' non vengono configurati. Il DEFAULT
-- resta dopo la patch, come in gov_pay.sql: chi inserisce domini senza
-- conoscere la colonna continua a funzionare.
ALTER TABLE domini ADD COLUMN IF NOT EXISTS pagamento_sito BOOLEAN DEFAULT false NOT NULL;

-- ===========================================================================
-- Migrazione dei dati al modello v3
-- ===========================================================================
-- Porta i dati v2 nel modello delle posizioni debitorie di
-- govpay-common-pendenze, con le regole dei suoi script
-- migrazione/05_documenti_orfani.sql e 06_opzioni_pagamento_documenti_esistenti.sql
-- (versione PostgreSQL): i versamenti di un documento si raggruppano per
-- debitore, e ogni debitore ha una riga in debitori, una in pd_debitori e le
-- proprie opzioni di pagamento.
-- Gira a ogni aggiornamento ed e' rieseguibile: ogni passo considera solo i
-- versamenti senza opzione di pagamento. I casi che non si possono migrare, o che
-- vanno controllati, finiscono in migrazione_v3_scarti, svuotata a ogni
-- esecuzione: dopo averli corretti si riesegue la patch. In fondo un riepilogo
-- riporta il numero di casi per motivo.
-- Le tabelle gp_mig_* sono di lavoro e vengono eliminate in coda; all'inizio si
-- eliminano quelle rimaste da un'esecuzione interrotta. Gli id delle righe nuove
-- si prendono qui dalle sequence, per collegare le righe tra loro senza
-- rileggerle. HSQLDB non ha funzioni finestra: posizioni e numeri di rata si
-- contano con sottoquery. Il risultato di una CASE con valori di lunghezza
-- diversa e' per HSQLDB un CHAR, completato con spazi che restano anche
-- convertendolo in VARCHAR: tipologie e stati passano da TRIM, altrimenti la
-- libreria non li riconosce.

-- Casi dell'ultima esecuzione. Non e' in gov_pay.sql: si elimina a bonifica
-- conclusa, con DROP TABLE migrazione_v3_scarti.
CREATE TABLE IF NOT EXISTS migrazione_v3_scarti
(
	id_documento BIGINT,
	id_versamento BIGINT,
	motivo VARCHAR(35) NOT NULL,
	dettaglio VARCHAR(255),
	data TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL
);

DELETE FROM migrazione_v3_scarti;

DROP TABLE IF EXISTS gp_mig_causali;
DROP TABLE IF EXISTS gp_mig_gruppi;
DROP TABLE IF EXISTS gp_mig_soglie;

-- 1. Versamenti senza documento. In v3 ogni pendenza appartiene a una posizione
-- debitoria: per ciascuno si crea un documento 'MIGR-' || id del versamento, con
-- la causale come descrizione e la UO e le date del versamento. La causale v2 e'
-- '01 ' || base64(UTF-8), come la scrive Versamento.CausaleSemplice: la validita'
-- del base64 si controlla prima, perche' la decodifica di un testo non valido
-- interromperebbe la patch.
-- HSQLDB decodifica il base64 ma non converte byte UTF-8 in testo: lo fa la
-- query ricorsiva qui sotto, un carattere per passo, sulla rappresentazione
-- esadecimale dei byte. Un byte che non puo' aprire un carattere diventa U+FFFD.
-- E' una query e non una funzione perche' il corpo BEGIN ... END di una routine
-- non sopravvive a un esecutore che divide lo script a ogni ';'.
-- Se la causale manca o non si decodifica (i formati '02' e '03' non sono piu'
-- prodotti da nessun percorso di scrittura) la descrizione e' il codice della
-- pendenza; una causale presente ma non decodificabile si segnala. La decodifica
-- riguarda anche i versamenti gia' collegati a un documento 'MIGR-', perche' la
-- segnalazione si ripeta a ogni esecuzione. Si scartano i versamenti il cui
-- codice e' gia' usato da un documento della stessa applicazione e dello stesso
-- dominio.
CREATE TABLE gp_mig_causali
(
	id BIGINT NOT NULL,
	descrizione VARCHAR(1024)
);

INSERT INTO gp_mig_causali (id, descrizione)
WITH RECURSIVE decodifica (id, h, pos, testo) AS (
    SELECT v.id, LOWER(RAWTOHEX(FROM_BASE64(SUBSTRING(v.causale_versamento, 4)))), 1, CAST('' AS VARCHAR(1024))
      FROM versamenti v
     WHERE (v.id_documento IS NULL
            OR EXISTS (SELECT 1 FROM documenti d
                        WHERE d.id = v.id_documento AND d.cod_documento = 'MIGR-' || CAST(v.id AS VARCHAR(20))))
       AND SUBSTRING(v.causale_versamento, 1, 3) = '01 '
       AND REGEXP_MATCHES(SUBSTRING(v.causale_versamento, 4), '[A-Za-z0-9+/]+={0,2}')
       AND MOD(CHAR_LENGTH(SUBSTRING(v.causale_versamento, 4)), 4) = 0
    UNION ALL
    SELECT id, h,
           pos + 2 * CASE WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) < 192 THEN 1
                          WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) >= 240 THEN 4
                          WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) >= 224 THEN 3
                          ELSE 2 END,
           testo || CHAR(CASE WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) < 128 THEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1)
                              WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) < 192 THEN 65533
                              WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) >= 240 THEN (((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) - 240) * 262144 + (((POSITION(SUBSTRING(h, pos + 2, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 2 + 1, 1) IN '0123456789abcdef') - 1) - 128) * 4096
                                                    + (((POSITION(SUBSTRING(h, pos + 4, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 4 + 1, 1) IN '0123456789abcdef') - 1) - 128) * 64 + (((POSITION(SUBSTRING(h, pos + 6, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 6 + 1, 1) IN '0123456789abcdef') - 1) - 128)
                              WHEN ((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) >= 224 THEN (((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) - 224) * 4096 + (((POSITION(SUBSTRING(h, pos + 2, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 2 + 1, 1) IN '0123456789abcdef') - 1) - 128) * 64
                                                    + (((POSITION(SUBSTRING(h, pos + 4, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 4 + 1, 1) IN '0123456789abcdef') - 1) - 128)
                              ELSE (((POSITION(SUBSTRING(h, pos, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 1, 1) IN '0123456789abcdef') - 1) - 192) * 64 + (((POSITION(SUBSTRING(h, pos + 2, 1) IN '0123456789abcdef') - 1) * 16 + POSITION(SUBSTRING(h, pos + 2 + 1, 1) IN '0123456789abcdef') - 1) - 128) END)
      FROM decodifica
     WHERE pos < CHAR_LENGTH(h)
)
SELECT id, testo FROM decodifica WHERE pos >= CHAR_LENGTH(h);

INSERT INTO migrazione_v3_scarti (id_versamento, motivo, dettaglio)
SELECT v.id, 'COLLISIONE_COD_DOCUMENTO', 'MIGR-' || CAST(v.id AS VARCHAR(20))
  FROM versamenti v
 WHERE v.id_documento IS NULL
   AND EXISTS (SELECT 1 FROM documenti d
                WHERE d.cod_documento = 'MIGR-' || CAST(v.id AS VARCHAR(20))
                  AND d.id_applicazione = v.id_applicazione
                  AND d.id_dominio = v.id_dominio);

INSERT INTO documenti (cod_documento, descrizione, id_dominio, id_applicazione, id_unita_operativa,
        data_creazione, data_ultimo_aggiornamento)
SELECT 'MIGR-' || CAST(v.id AS VARCHAR(20)),
       COALESCE(NULLIF(c.descrizione, ''), v.cod_versamento_ente),
       v.id_dominio,
       v.id_applicazione,
       v.id_uo,
       v.data_creazione,
       v.data_ora_ultimo_aggiornamento
  FROM versamenti v
  LEFT JOIN gp_mig_causali c ON c.id = v.id
 WHERE v.id_documento IS NULL
   AND NOT EXISTS (SELECT 1 FROM migrazione_v3_scarti s WHERE s.id_versamento = v.id);

UPDATE versamenti v
   SET v.id_documento = (SELECT d.id FROM documenti d
                          WHERE d.cod_documento = 'MIGR-' || CAST(v.id AS VARCHAR(20))
                            AND d.id_applicazione = v.id_applicazione
                            AND d.id_dominio = v.id_dominio)
 WHERE v.id_documento IS NULL
   AND NOT EXISTS (SELECT 1 FROM migrazione_v3_scarti s WHERE s.id_versamento = v.id);

INSERT INTO migrazione_v3_scarti (id_documento, id_versamento, motivo, dettaglio)
SELECT v.id_documento, v.id, 'CAUSALE_NON_DECODIFICABILE', SUBSTRING(v.causale_versamento, 1, 255)
  FROM versamenti v
  JOIN documenti d ON d.id = v.id_documento
  LEFT JOIN gp_mig_causali c ON c.id = v.id
 WHERE d.cod_documento = 'MIGR-' || CAST(v.id AS VARCHAR(20))
   AND v.causale_versamento IS NOT NULL
   AND NULLIF(c.descrizione, '') IS NULL;

-- 2. Versamenti senza identificativo del debitore: non si puo' creare il
-- debitore, restano fuori dalla migrazione.
INSERT INTO migrazione_v3_scarti (id_documento, id_versamento, motivo)
SELECT v.id_documento, v.id, 'DEBITORE_ASSENTE'
  FROM versamenti v
 WHERE v.id_documento IS NOT NULL
   AND v.id_opzione_pagamento IS NULL
   AND COALESCE(TRIM(v.debitore_identificativo), '') = '';

-- 3. Gruppi (documento, debitore) da migrare: i versamenti senza opzione di un
-- documento, raggruppati per debitore_identificativo senza distinzione tra
-- maiuscole e minuscole. Classificazione di cod_rata dentro il gruppo:
--  A) tutti NULL: una SOLUZIONE_UNICA con tutti i versamenti;
--  B) tutti numerici, senza ripetizioni: un PIANO_RATEALE;
--  C) tutti soglie (ENTRO<gg>, OLTRE<gg>, RIDOTTO, SCONTATO), senza ripetizioni:
--     un'opzione per versamento.
-- Stato per A e B: ANNULLATA se tutti i versamenti sono ANNULLATO, ATTIVATA se
-- almeno uno e' in uno stato diverso da NON_ESEGUITO e ANNULLATO, DISPONIBILE
-- altrimenti. La posizione del debitore e' l'ordine di prima comparsa nel
-- documento, dopo i debitori gia' migrati.
CREATE TABLE gp_mig_gruppi
(
	id_documento BIGINT NOT NULL,
	chiave VARCHAR(35) NOT NULL,
	primo_versamento BIGINT NOT NULL,
	cod_rate VARCHAR(255),
	tipologia VARCHAR(35),
	stato VARCHAR(35),
	gia_migrato INT NOT NULL,
	posizione INT,
	id_debitore BIGINT,
	id_pd_debitore BIGINT,
	id_opzione BIGINT
);

INSERT INTO gp_mig_gruppi (id_documento, chiave, primo_versamento, cod_rate, tipologia, stato, gia_migrato)
SELECT c.id_documento, c.chiave, c.primo_versamento, c.cod_rate,
       TRIM(CASE WHEN c.n_null = c.totale THEN 'SOLUZIONE_UNICA'
                 WHEN c.n_numerico = c.totale AND c.n_numerico_distinti = c.totale THEN 'PIANO_RATEALE'
                 WHEN c.n_soglia = c.totale AND c.n_soglia_distinti = c.totale THEN 'SOGLIE'
            END),
       TRIM(CASE WHEN c.n_annullato = c.totale THEN 'ANNULLATA'
                 WHEN c.n_altro > 0 THEN 'ATTIVATA'
                 ELSE 'DISPONIBILE'
            END),
       CASE WHEN EXISTS (SELECT 1 FROM pd_debitori pd JOIN debitori d ON d.id = pd.id_debitore
                          WHERE pd.id_documento = c.id_documento AND UPPER(d.identificativo) = c.chiave)
            THEN 1 ELSE 0 END
  FROM (SELECT v.id_documento, UPPER(v.debitore_identificativo) AS chiave,
               MIN(v.id) AS primo_versamento,
               COUNT(*) AS totale,
               SUM(CASE WHEN v.cod_rata IS NULL THEN 1 ELSE 0 END) AS n_null,
               SUM(CASE WHEN REGEXP_MATCHES(v.cod_rata, '[1-9][0-9]*') THEN 1 ELSE 0 END) AS n_numerico,
               COUNT(DISTINCT CASE WHEN REGEXP_MATCHES(v.cod_rata, '[1-9][0-9]*') THEN CAST(v.cod_rata AS BIGINT) END) AS n_numerico_distinti,
               SUM(CASE WHEN REGEXP_MATCHES(v.cod_rata, 'ENTRO[0-9]+|OLTRE[0-9]+|RIDOTTO|SCONTATO') THEN 1 ELSE 0 END) AS n_soglia,
               COUNT(DISTINCT CASE WHEN REGEXP_MATCHES(v.cod_rata, 'ENTRO[0-9]+|OLTRE[0-9]+|RIDOTTO|SCONTATO') THEN v.cod_rata END) AS n_soglia_distinti,
               SUM(CASE WHEN v.stato_versamento = 'ANNULLATO' THEN 1 ELSE 0 END) AS n_annullato,
               SUM(CASE WHEN v.stato_versamento NOT IN ('NON_ESEGUITO', 'ANNULLATO') THEN 1 ELSE 0 END) AS n_altro,
               SUBSTRING(GROUP_CONCAT(COALESCE(v.cod_rata, 'NULL') ORDER BY v.id SEPARATOR ','), 1, 200) AS cod_rate
          FROM versamenti v
         WHERE v.id_documento IS NOT NULL
           AND v.id_opzione_pagamento IS NULL
           AND COALESCE(TRIM(v.debitore_identificativo), '') <> ''
         GROUP BY v.id_documento, UPPER(v.debitore_identificativo)) c;

INSERT INTO migrazione_v3_scarti (id_documento, id_versamento, motivo, dettaglio)
SELECT g.id_documento, g.primo_versamento, 'COD_RATA_ANOMALO', SUBSTRING(g.chiave || ': ' || g.cod_rate, 1, 255)
  FROM gp_mig_gruppi g
 WHERE g.tipologia IS NULL;

-- Versamenti aggiunti da v2 a un debitore gia' migrato: la migrazione non li
-- collega, perche' non e' certo a quale opzione del debitore appartengano.
-- Lo fa, quando e' chiaro, il passo R1 di migrazione/riallineamento-v3.sql;
-- gli altri si segnalano.
INSERT INTO migrazione_v3_scarti (id_documento, id_versamento, motivo, dettaglio)
SELECT g.id_documento, g.primo_versamento, 'NON_COLLEGABILE', SUBSTRING(g.chiave || ': ' || g.cod_rate, 1, 255)
  FROM gp_mig_gruppi g
 WHERE g.tipologia IS NOT NULL AND g.gia_migrato = 1;

DELETE FROM gp_mig_gruppi WHERE tipologia IS NULL OR gia_migrato = 1;

UPDATE gp_mig_gruppi g
   SET g.posizione = COALESCE((SELECT MAX(pd.posizione) + 1 FROM pd_debitori pd WHERE pd.id_documento = g.id_documento), 0)
                     + (SELECT COUNT(*) FROM gp_mig_gruppi g2
                         WHERE g2.id_documento = g.id_documento AND g2.primo_versamento < g.primo_versamento),
       g.id_debitore = NEXT VALUE FOR seq_debitori,
       g.id_pd_debitore = NEXT VALUE FOR seq_pd_debitori;

UPDATE gp_mig_gruppi
   SET id_opzione = NEXT VALUE FOR seq_opzioni_pagamento
 WHERE tipologia <> 'SOGLIE';

-- 4. Debitori, dai campi debitore_* del primo versamento del gruppo. Telefono e
-- fax non hanno una colonna di destinazione e restano su versamenti.
-- debitore_tipo e' facoltativo in v2 ma obbligatorio in v3: se manca, G per una
-- partita IVA (11 cifre), F altrimenti.
INSERT INTO debitori (id, tipo, identificativo, anagrafica, indirizzo, civico, cap, localita,
        provincia, nazione, email, cellulare)
SELECT g.id_debitore,
       COALESCE(v.debitore_tipo, CASE WHEN REGEXP_MATCHES(v.debitore_identificativo, '[0-9]{11}') THEN 'G' ELSE 'F' END),
       v.debitore_identificativo, v.debitore_anagrafica, v.debitore_indirizzo, v.debitore_civico,
       v.debitore_cap, v.debitore_localita, v.debitore_provincia, v.debitore_nazione,
       v.debitore_email, v.debitore_cellulare
  FROM gp_mig_gruppi g
  JOIN versamenti v ON v.id = g.primo_versamento;

INSERT INTO pd_debitori (id, id_documento, id_debitore, posizione)
SELECT g.id_pd_debitore, g.id_documento, g.id_debitore, g.posizione
  FROM gp_mig_gruppi g;

-- 5. Opzioni A e B: una per gruppo, con tutti i suoi versamenti. numero_rata e'
-- cod_rata per il piano rateale; per la soluzione unica 1..n in ordine di id.
INSERT INTO opzioni_pagamento (id, id_opzione_pagamento, id_pd_debitore, tipologia, stato, versione,
        data_creazione, data_ultimo_aggiornamento)
SELECT g.id_opzione, UUID(), g.id_pd_debitore, g.tipologia, g.stato, 0, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
  FROM gp_mig_gruppi g
 WHERE g.tipologia <> 'SOGLIE';

MERGE INTO versamenti v
USING (SELECT c.id, g.id_opzione,
              CASE WHEN g.tipologia = 'PIANO_RATEALE' THEN CAST(c.cod_rata AS INT)
                   ELSE (SELECT COUNT(*) FROM versamenti p
                          WHERE p.id_documento = c.id_documento
                            AND p.id_opzione_pagamento IS NULL
                            AND UPPER(p.debitore_identificativo) = g.chiave
                            AND p.id <= c.id)
              END AS numero_rata
         FROM versamenti c
         JOIN gp_mig_gruppi g ON g.id_documento = c.id_documento AND g.chiave = UPPER(c.debitore_identificativo)
        WHERE c.id_opzione_pagamento IS NULL
          AND g.tipologia <> 'SOGLIE') n
   ON (v.id = n.id)
 WHEN MATCHED THEN UPDATE SET v.id_opzione_pagamento = n.id_opzione, v.numero_rata = n.numero_rata;

-- 6. Opzioni C: una per versamento, SOLUZIONE_UNICA_ENTRO/_OLTRE con i giorni dal
-- codice, SOLUZIONE_UNICA_RIDOTTO/_SCONTATO senza giorni; numero_rata 1. Lo stato
-- viene dal suo versamento.
CREATE TABLE gp_mig_soglie
(
	id_versamento BIGINT NOT NULL,
	id_pd_debitore BIGINT NOT NULL,
	tipologia VARCHAR(35) NOT NULL,
	giorni INT,
	stato VARCHAR(35) NOT NULL,
	id_opzione BIGINT
);

INSERT INTO gp_mig_soglie (id_versamento, id_pd_debitore, tipologia, giorni, stato)
SELECT c.id, g.id_pd_debitore,
       TRIM(CASE WHEN c.cod_rata LIKE 'ENTRO%' THEN 'SOLUZIONE_UNICA_ENTRO'
                 WHEN c.cod_rata LIKE 'OLTRE%' THEN 'SOLUZIONE_UNICA_OLTRE'
                 WHEN c.cod_rata = 'SCONTATO' THEN 'SOLUZIONE_UNICA_SCONTATO'
                 ELSE 'SOLUZIONE_UNICA_RIDOTTO'
            END),
       CASE WHEN c.cod_rata LIKE 'ENTRO%' OR c.cod_rata LIKE 'OLTRE%'
            THEN CAST(SUBSTRING(c.cod_rata, 6) AS INT)
       END,
       TRIM(CASE WHEN c.stato_versamento = 'NON_ESEGUITO' THEN 'DISPONIBILE'
                 WHEN c.stato_versamento = 'ANNULLATO' THEN 'ANNULLATA'
                 ELSE 'ATTIVATA'
            END)
  FROM versamenti c
  JOIN gp_mig_gruppi g ON g.id_documento = c.id_documento AND g.chiave = UPPER(c.debitore_identificativo)
 WHERE c.id_opzione_pagamento IS NULL
   AND g.tipologia = 'SOGLIE';

UPDATE gp_mig_soglie SET id_opzione = NEXT VALUE FOR seq_opzioni_pagamento;

INSERT INTO opzioni_pagamento (id, id_opzione_pagamento, id_pd_debitore, tipologia, giorni, stato, versione,
        data_creazione, data_ultimo_aggiornamento)
SELECT s.id_opzione, UUID(), s.id_pd_debitore, s.tipologia, s.giorni, s.stato, 0, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
  FROM gp_mig_soglie s;

MERGE INTO versamenti v
USING gp_mig_soglie s
   ON (v.id = s.id_versamento)
 WHEN MATCHED THEN UPDATE SET v.id_opzione_pagamento = s.id_opzione, v.numero_rata = 1;

-- 7. Colonne di documenti che v2 ha solo sui versamenti.
-- Date: data_creazione la minima dei versamenti, data_ultimo_aggiornamento la
-- massima, solo sui documenti che hanno ancora il valore 1970-01-01 dato
-- dall'aggiunta delle colonne; un documento scritto da v3 ha date proprie.
-- Unita' operativa: copiata solo se tutti i versamenti hanno la stessa, non
-- nulla; con UO diverse, o con versamenti senza UO, il documento resta senza e si
-- segnala, perche' la UO decide chi vede la posizione. I versamenti scritti da
-- v3 non hanno id_uo e non contano.
-- Data di pubblicazione: la piu' tarda dei versamenti, troncata al giorno, cosi'
-- nessuna pendenza e' pagabile prima della propria data; solo sui documenti
-- migrati in questa esecuzione e senza una data propria.
-- Date ACA (data_ultima_modifica_aca, data_ultima_comunicazione_aca): non si
-- migrano. Il massimo dei versamenti nasconderebbe quelli ancora da inviare, e la
-- comunicazione di un versamento v2 non dimostra che la posizione sia gia' su
-- GPD: finche' data_ultima_modifica_aca e' NULL govpay-aca-batch non seleziona la
-- posizione.
MERGE INTO documenti d
USING (SELECT v.id_documento,
              MIN(v.data_creazione) AS data_creazione,
              MAX(v.data_ora_ultimo_aggiornamento) AS data_ultimo_aggiornamento
         FROM versamenti v
        WHERE v.id_documento IS NOT NULL
        GROUP BY v.id_documento) x
   ON (d.id = x.id_documento AND d.data_creazione = TIMESTAMP '1970-01-01 00:00:00')
 WHEN MATCHED THEN UPDATE
  SET d.data_creazione = x.data_creazione,
      d.data_ultimo_aggiornamento = x.data_ultimo_aggiornamento;

MERGE INTO documenti d
USING (SELECT v.id_documento, MAX(v.id_uo) AS id_uo
         FROM versamenti v
        WHERE v.id_documento IS NOT NULL
        GROUP BY v.id_documento
       HAVING COUNT(v.id_uo) = COUNT(*) AND COUNT(DISTINCT v.id_uo) = 1) x
   ON (d.id = x.id_documento AND d.id_unita_operativa IS NULL)
 WHEN MATCHED THEN UPDATE SET d.id_unita_operativa = x.id_uo;

INSERT INTO migrazione_v3_scarti (id_documento, motivo, dettaglio)
SELECT v.id_documento, 'UO_DISCORDANTE',
       SUBSTRING(CAST(COUNT(*) AS VARCHAR(20)) || ' versamenti, ' || CAST(COUNT(v.id_uo) AS VARCHAR(20)) || ' con UO: '
                 || COALESCE(GROUP_CONCAT(DISTINCT v.id_uo ORDER BY v.id_uo SEPARATOR ','), ''), 1, 255)
  FROM versamenti v
  JOIN documenti d ON d.id = v.id_documento
 WHERE d.id_unita_operativa IS NULL
 GROUP BY v.id_documento
HAVING COUNT(DISTINCT v.id_uo) > 1
    OR (COUNT(v.id_uo) > 0 AND COUNT(v.id_uo) < COUNT(*));

MERGE INTO documenti d
USING (SELECT v.id_documento, CAST(MAX(v.data_pubblicazione) AS DATE) AS data_pubblicazione
         FROM versamenti v
        WHERE v.id_documento IN (SELECT g.id_documento FROM gp_mig_gruppi g)
        GROUP BY v.id_documento
       HAVING MAX(v.data_pubblicazione) IS NOT NULL) x
   ON (d.id = x.id_documento AND d.data_pubblicazione IS NULL)
 WHEN MATCHED THEN UPDATE SET d.data_pubblicazione = x.data_pubblicazione;

DROP TABLE gp_mig_causali;
DROP TABLE gp_mig_gruppi;
DROP TABLE gp_mig_soglie;

-- 8. Mutua esclusione sull'intera posizione: le opzioni DISPONIBILI di una
-- posizione che ne ha una ATTIVATA, di qualunque suo debitore, non sono piu'
-- praticabili e diventano ANNULLATA, insieme ai loro versamenti, come fa
-- PosizioneDebitoriaService.attiva() della libreria. Vale su tutta la tabella, non
-- solo sulle righe appena migrate. Due opzioni ATTIVATA nella stessa posizione si
-- lasciano come sono. Prima i versamenti: dopo, le opzioni da annullare non
-- sarebbero piu' riconoscibili.
UPDATE versamenti v
   SET v.stato_versamento = 'ANNULLATO',
       v.data_ora_ultimo_aggiornamento = CURRENT_TIMESTAMP
 WHERE v.stato_versamento = 'NON_ESEGUITO'
   AND v.id_opzione_pagamento IN (
       SELECT op.id FROM opzioni_pagamento op
         JOIN pd_debitori pd ON pd.id = op.id_pd_debitore
        WHERE op.stato = 'DISPONIBILE'
          AND EXISTS (SELECT 1 FROM opzioni_pagamento altra
                        JOIN pd_debitori pd_altra ON pd_altra.id = altra.id_pd_debitore
                       WHERE pd_altra.id_documento = pd.id_documento
                         AND altra.stato = 'ATTIVATA'));

UPDATE opzioni_pagamento op
   SET op.stato = 'ANNULLATA',
       op.data_ultimo_aggiornamento = CURRENT_TIMESTAMP
 WHERE op.stato = 'DISPONIBILE'
   AND EXISTS (SELECT 1 FROM pd_debitori pd
                 JOIN pd_debitori pd_altra ON pd_altra.id_documento = pd.id_documento
                 JOIN opzioni_pagamento altra ON altra.id_pd_debitore = pd_altra.id
                WHERE pd.id = op.id_pd_debitore
                  AND altra.stato = 'ATTIVATA');

-- Data di ultimo aggiornamento delle posizioni, solo in avanti: la piu' recente
-- tra quella del documento e quelle dei suoi versamenti. L'annullamento qui sopra
-- modifica i versamenti, e il core v2, fino al passaggio a v3, li aggiorna senza
-- toccare il documento.
MERGE INTO documenti d
USING (SELECT v.id_documento, MAX(v.data_ora_ultimo_aggiornamento) AS massima
          FROM versamenti v
         WHERE v.id_documento IS NOT NULL
         GROUP BY v.id_documento) x
   ON (d.id = x.id_documento AND x.massima > d.data_ultimo_aggiornamento)
 WHEN MATCHED THEN UPDATE SET d.data_ultimo_aggiornamento = x.massima;

-- 9. Debitori senza opzioni di pagamento: non dovrebbero esistere, se compaiono
-- derivano da dati scritti fuori dalla migrazione e vanno completati a mano.
INSERT INTO migrazione_v3_scarti (id_documento, motivo, dettaglio)
SELECT pd.id_documento, 'DEBITORE_SENZA_OPZIONI', d.identificativo
  FROM pd_debitori pd
  JOIN debitori d ON d.id = pd.id_debitore
 WHERE pd.data_rimozione IS NULL
   AND NOT EXISTS (SELECT 1 FROM opzioni_pagamento op WHERE op.id_pd_debitore = pd.id);

-- SqlTool non conferma da solo le modifiche: senza COMMIT, a fine script le annulla.
COMMIT;

-- Riepilogo dei casi da controllare, per motivo. Il dettaglio e' in
-- migrazione_v3_scarti.
SELECT 'migrazione_v3_scarti: ' || CAST(COUNT(*) AS VARCHAR(20)) || ' casi ' || motivo AS riepilogo
  FROM migrazione_v3_scarti
 GROUP BY motivo
 ORDER BY motivo;
