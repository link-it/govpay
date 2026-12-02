-- 3.11.0

-- Issue #901: modello v3 delle posizioni debitorie di govpay-common-pendenze.
-- Nuove colonne su documenti e versamenti, nuove tabelle debitori, pd_debitori
-- e opzioni_pagamento (govpay-common-pendenze#26: ogni debitore della posizione
-- ha le proprie opzioni di pagamento). Le colonne NOT NULL mantengono il DEFAULT
-- anche dopo la patch, come in gov_pay.sql: il core v2 continua a inserire righe
-- in documenti e versamenti senza conoscerle.
-- Le guardie sono quelle della 3.10.0: condizione su information_schema e
-- statement preparato, con 'DO 0' come ramo a vuoto.

-- documenti.descrizione da 255 a 1024 caratteri, come causale_versamento:
-- govpay-common-pendenze vi riporta la causale intera dei versamenti migrati
-- senza documento.
-- La guardia evita di rieseguire il MODIFY, che oltre i 255 byte riscrive la
-- tabella.
SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'documenti'
        AND column_name = 'descrizione'
        AND character_maximum_length < 1024) > 0,
    'ALTER TABLE documenti MODIFY COLUMN descrizione VARCHAR(1024) NOT NULL COMMENT ''Descrizione del documento''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

-- Colonne della posizione debitoria. id_unita_operativa non ha FK verso uo,
-- come nella libreria.
SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'documenti'
        AND column_name = 'id_unita_operativa') = 0,
    'ALTER TABLE documenti ADD COLUMN id_unita_operativa BIGINT COMMENT ''Identificativo dell\\''unita operativa della posizione debitoria''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'documenti'
        AND column_name = 'data_pubblicazione') = 0,
    'ALTER TABLE documenti ADD COLUMN data_pubblicazione DATE COMMENT ''Data di pubblicazione della posizione debitoria''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'documenti'
        AND column_name = 'data_ultima_modifica_aca') = 0,
    'ALTER TABLE documenti ADD COLUMN data_ultima_modifica_aca DATETIME(3) COMMENT ''Data ultima modifica rilevante per l\\''ACA''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'documenti'
        AND column_name = 'data_ultima_comunicazione_aca') = 0,
    'ALTER TABLE documenti ADD COLUMN data_ultima_comunicazione_aca DATETIME(3) COMMENT ''Data ultima comunicazione all\\''ACA''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'documenti'
        AND column_name = 'data_creazione') = 0,
    'ALTER TABLE documenti ADD COLUMN data_creazione DATETIME(3) NOT NULL DEFAULT ''1970-01-01 00:00:00'' COMMENT ''Data di creazione del documento''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'documenti'
        AND column_name = 'data_ultimo_aggiornamento') = 0,
    'ALTER TABLE documenti ADD COLUMN data_ultimo_aggiornamento DATETIME(3) NOT NULL DEFAULT ''1970-01-01 00:00:00'' COMMENT ''Data di ultimo aggiornamento del documento''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'documenti'
        AND column_name = 'versione') = 0,
    'ALTER TABLE documenti ADD COLUMN versione BIGINT NOT NULL DEFAULT 0 COMMENT ''Versione per il lock ottimistico di govpay-common-pendenze''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

-- link-it/govpay-common-pendenze#14: posizione debitoria anomala. anomalo e
-- descrizione_stato sono gli analoghi di versamenti.anomalo e
-- versamenti.descrizione_stato a livello di posizione; il DEFAULT copre gli
-- inserimenti del core, che non conosce le colonne.
SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'documenti'
        AND column_name = 'anomalo') = 0,
    'ALTER TABLE documenti ADD COLUMN anomalo BOOLEAN NOT NULL DEFAULT false COMMENT ''Indica se la posizione debitoria e'''' anomala''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'documenti'
        AND column_name = 'descrizione_stato') = 0,
    'ALTER TABLE documenti ADD COLUMN descrizione_stato VARCHAR(255) COMMENT ''Descrizione dello stato della posizione debitoria''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

-- data_creazione e data_ultimo_aggiornamento nascono con il valore 1970-01-01 sulle
-- righe esistenti: la migrazione dei dati in coda sostituisce solo quello, con le
-- date dei versamenti. Il DEFAULT diventa poi CURRENT_TIMESTAMP, come in
-- gov_pay.sql, per i documenti che il core v2 crea dopo l'aggiornamento.
ALTER TABLE documenti MODIFY COLUMN data_creazione DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) COMMENT 'Data di creazione del documento';
ALTER TABLE documenti MODIFY COLUMN data_ultimo_aggiornamento DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) COMMENT 'Data di ultimo aggiornamento del documento';

SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.statistics
      WHERE table_schema = DATABASE()
        AND table_name = 'documenti'
        AND index_name = 'idx_doc_app_data_creaz') = 0,
    'CREATE INDEX idx_doc_app_data_creaz ON documenti (id_applicazione,data_creazione,id)',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

-- Debitori della posizione debitoria (govpay-common-pendenze#26): in debitori
-- l'anagrafica, una riga per ogni legame con una posizione; in pd_debitori il
-- legame, con l'ordine del debitore nella posizione e la data della sua
-- rimozione logica. Le opzioni di pagamento appartengono al debitore.
CREATE TABLE IF NOT EXISTS debitori
(
	tipo VARCHAR(1) NOT NULL COMMENT 'Tipo soggetto, persona fisica (F) o giuridica (G)',
	identificativo VARCHAR(35) NOT NULL COMMENT 'Codice fiscale o partita iva del soggetto',
	anagrafica VARCHAR(70) COMMENT 'Nome e cognome o ragione sociale',
	indirizzo VARCHAR(70) COMMENT 'Indirizzo',
	civico VARCHAR(16) COMMENT 'Numero civico',
	cap VARCHAR(16) COMMENT 'CAP',
	localita VARCHAR(35) COMMENT 'Localita\'',
	provincia VARCHAR(35) COMMENT 'Provincia',
	nazione VARCHAR(2) COMMENT 'Nazione',
	email VARCHAR(256) COMMENT 'Indirizzo email',
	cellulare VARCHAR(35) COMMENT 'Numero di cellulare',
	-- fk/pk columns
	id BIGINT AUTO_INCREMENT COMMENT 'Identificativo fisico',
	-- fk/pk keys constraints
	CONSTRAINT pk_debitori PRIMARY KEY (id)
)ENGINE INNODB CHARACTER SET latin1 COLLATE latin1_general_cs COMMENT 'Debitori delle posizioni debitorie, una riga per ogni legame con una posizione';

SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.statistics
      WHERE table_schema = DATABASE()
        AND table_name = 'debitori'
        AND index_name = 'idx_deb_identificativo') = 0,
    'CREATE INDEX idx_deb_identificativo ON debitori (identificativo)',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

CREATE TABLE IF NOT EXISTS pd_debitori
(
	posizione INT NOT NULL COMMENT 'Ordine del debitore nella posizione debitoria',
	data_rimozione DATETIME(3) COMMENT 'Data della rimozione logica del debitore',
	-- fk/pk columns
	id BIGINT AUTO_INCREMENT COMMENT 'Identificativo fisico',
	id_documento BIGINT NOT NULL COMMENT 'Riferimento alla posizione debitoria',
	id_debitore BIGINT NOT NULL COMMENT 'Riferimento al debitore',
	-- unique constraints
	CONSTRAINT unique_pd_debitori_1 UNIQUE (id_documento,id_debitore),
	-- fk/pk keys constraints
	CONSTRAINT fk_pdd_id_documento FOREIGN KEY (id_documento) REFERENCES documenti(id),
	CONSTRAINT fk_pdd_id_debitore FOREIGN KEY (id_debitore) REFERENCES debitori(id),
	CONSTRAINT pk_pd_debitori PRIMARY KEY (id)
)ENGINE INNODB CHARACTER SET latin1 COLLATE latin1_general_cs COMMENT 'Debitori delle posizioni debitorie, a cui si agganciano le opzioni di pagamento';

SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.statistics
      WHERE table_schema = DATABASE()
        AND table_name = 'pd_debitori'
        AND index_name = 'idx_pdd_id_debitore') = 0,
    'CREATE INDEX idx_pdd_id_debitore ON pd_debitori (id_debitore)',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

-- Opzioni di pagamento dei debitori della posizione debitoria.
CREATE TABLE IF NOT EXISTS opzioni_pagamento
(
	id_opzione_pagamento BINARY(16) NOT NULL COMMENT 'Identificativo UUID dell\'opzione di pagamento',
	tipologia VARCHAR(35) NOT NULL COMMENT 'Tipologia dell\'opzione di pagamento',
	giorni INT COMMENT 'Giorni per le tipologie SOLUZIONE_UNICA_ENTRO e SOLUZIONE_UNICA_OLTRE',
	stato VARCHAR(35) NOT NULL COMMENT 'Stato dell\'opzione di pagamento',
	data_inizio_validita DATE COMMENT 'Data di inizio validita\'',
	data_scadenza DATE COMMENT 'Data di scadenza',
	data_creazione DATETIME(3) NOT NULL COMMENT 'Data di creazione',
	data_ultimo_aggiornamento DATETIME(3) NOT NULL COMMENT 'Data di ultimo aggiornamento',
	versione BIGINT NOT NULL COMMENT 'Versione per il lock ottimistico di govpay-common-pendenze',
	-- fk/pk columns
	id BIGINT AUTO_INCREMENT COMMENT 'Identificativo fisico',
	id_pd_debitore BIGINT NOT NULL COMMENT 'Riferimento al debitore della posizione debitoria',
	-- unique constraints
	CONSTRAINT unique_opzioni_pagamento_1 UNIQUE (id_opzione_pagamento),
	-- fk/pk keys constraints
	CONSTRAINT fk_opz_id_pd_debitore FOREIGN KEY (id_pd_debitore) REFERENCES pd_debitori(id),
	CONSTRAINT pk_opzioni_pagamento PRIMARY KEY (id)
)ENGINE INNODB CHARACTER SET latin1 COLLATE latin1_general_cs COMMENT 'Opzioni di pagamento delle posizioni debitorie';

SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.statistics
      WHERE table_schema = DATABASE()
        AND table_name = 'opzioni_pagamento'
        AND index_name = 'idx_opz_id_pd_debitore') = 0,
    'CREATE INDEX idx_opz_id_pd_debitore ON opzioni_pagamento (id_pd_debitore)',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

-- Collegamento della pendenza all'opzione di pagamento. Le righe create dalle
-- API v2 restano senza opzione, con numero_rata al valore di DEFAULT.
SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'versamenti'
        AND column_name = 'numero_rata') = 0,
    'ALTER TABLE versamenti ADD COLUMN numero_rata INT NOT NULL DEFAULT -1 COMMENT ''Numero della rata nell\\''opzione di pagamento del modello v3''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'versamenti'
        AND column_name = 'id_opzione_pagamento') = 0,
    'ALTER TABLE versamenti ADD COLUMN id_opzione_pagamento BIGINT COMMENT ''Riferimento all\\''opzione di pagamento del modello v3''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.table_constraints
      WHERE table_schema = DATABASE()
        AND table_name = 'versamenti'
        AND constraint_name = 'fk_vrs_id_opzione_pagamento') = 0,
    'ALTER TABLE versamenti ADD CONSTRAINT fk_vrs_id_opzione_pagamento FOREIGN KEY (id_opzione_pagamento) REFERENCES opzioni_pagamento(id)',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.statistics
      WHERE table_schema = DATABASE()
        AND table_name = 'versamenti'
        AND index_name = 'idx_vrs_id_opz_pagamento') = 0,
    'CREATE INDEX idx_vrs_id_opz_pagamento ON versamenti (id_opzione_pagamento)',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;


-- govpay-pafornode-api#6: la riga rpt nasce solo all'arrivo della ricevuta,
-- anche per uno IUV che GovPay non conosce (stazione in broadcast). In quel
-- caso id_versamento resta NULL e id_applicazione riporta l'applicazione
-- ricavata dal dominio; per le ricevute con pendenza resta NULL.
-- Nessuna FK su rpt, come per id_versamento: gov_pay.sql le toglie per le
-- prestazioni.
-- La guardia evita di rieseguire il MODIFY, che riscrive la tabella.
SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'rpt'
        AND column_name = 'id_versamento'
        AND is_nullable = 'NO') = 1,
    'ALTER TABLE rpt MODIFY COLUMN id_versamento BIGINT COMMENT ''Riferimento alla pendenza oggetto della richeista di pagmaento''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'rpt'
        AND column_name = 'id_applicazione') = 0,
    'ALTER TABLE rpt ADD COLUMN id_applicazione BIGINT COMMENT ''Riferimento all\\''applicazione del dominio, solo per una ricevuta senza pendenza''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;


-- govpay-pendenze-api#13: l'ente consente il pagamento degli avvisi dal proprio
-- sito. govpay-pendenze-api lo riporta nella stampa degli avvisi, con la frase
-- "oppure sul sito di <ente>" della specifica pagoPA. Gli enti esistenti hanno
-- false, la variante senza sito, finche' non vengono configurati. Il DEFAULT
-- resta dopo la patch, come in gov_pay.sql: chi inserisce domini senza
-- conoscere la colonna continua a funzionare.
SET @gp_sql := IF(
    (SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema = DATABASE()
        AND table_name = 'domini'
        AND column_name = 'pagamento_sito') = 0,
    'ALTER TABLE domini ADD COLUMN pagamento_sito BOOLEAN NOT NULL DEFAULT false COMMENT ''Indica se l\\''ente consente il pagamento degli avvisi dal proprio sito''',
    'DO 0');
PREPARE gp_stmt FROM @gp_sql;
EXECUTE gp_stmt;
DEALLOCATE PREPARE gp_stmt;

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
-- Le tabelle gp_mig_* sono di lavoro e vengono eliminate in coda. Sono tabelle
-- normali e non TEMPORARY perche' MySQL non permette di leggere due volte una
-- tabella temporanea nella stessa istruzione. Gli id delle righe nuove si
-- assegnano qui, a partire dal massimo esistente, per collegare le righe tra loro
-- senza rileggerle.

-- Casi dell'ultima esecuzione. Non e' in gov_pay.sql: si elimina a bonifica
-- conclusa, con DROP TABLE migrazione_v3_scarti.
CREATE TABLE IF NOT EXISTS migrazione_v3_scarti
(
	id_documento BIGINT COMMENT 'Documento interessato',
	id_versamento BIGINT COMMENT 'Versamento interessato',
	motivo VARCHAR(35) NOT NULL COMMENT 'Motivo della segnalazione',
	dettaglio VARCHAR(255) COMMENT 'Dato che ha causato la segnalazione',
	data DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) COMMENT 'Data della migrazione'
)ENGINE INNODB CHARACTER SET latin1 COLLATE latin1_general_cs COMMENT 'Casi della migrazione al modello v3 da controllare (Issue #901)';

DELETE FROM migrazione_v3_scarti;

DROP TABLE IF EXISTS gp_mig_gruppi;
DROP TABLE IF EXISTS gp_mig_ordine;
DROP TABLE IF EXISTS gp_mig_rate;
DROP TABLE IF EXISTS gp_mig_soglie;

-- 1. Versamenti senza documento. In v3 ogni pendenza appartiene a una posizione
-- debitoria: per ciascuno si crea un documento 'MIGR-' || id del versamento, con
-- la causale come descrizione e la UO e le date del versamento. La causale v2 e'
-- '01 ' || base64(UTF-8), come la scrive Versamento.CausaleSemplice: la validita'
-- del base64 si controlla prima, perche' su MariaDB FROM_BASE64 di un testo non
-- valido e' un errore, non NULL. Il testo decodificato si converte in latin1, il
-- set di caratteri delle tabelle: i caratteri che latin1 non ha diventano '?'.
-- Se la causale manca o non si decodifica (i formati '02' e '03' non sono piu'
-- prodotti da nessun percorso di scrittura) la descrizione e' il codice della
-- pendenza; una causale presente ma non decodificabile si segnala. Si scartano i
-- versamenti il cui codice e' gia' usato da un documento della stessa
-- applicazione e dello stesso dominio.
INSERT INTO migrazione_v3_scarti (id_versamento, motivo, dettaglio)
SELECT v.id, 'COLLISIONE_COD_DOCUMENTO', CONCAT('MIGR-', v.id)
  FROM versamenti v
 WHERE v.id_documento IS NULL
   AND EXISTS (SELECT 1 FROM documenti d
                WHERE d.cod_documento = CONCAT('MIGR-', v.id)
                  AND d.id_applicazione = v.id_applicazione
                  AND d.id_dominio = v.id_dominio);

INSERT INTO documenti (cod_documento, descrizione, id_dominio, id_applicazione, id_unita_operativa,
        data_creazione, data_ultimo_aggiornamento)
SELECT CONCAT('MIGR-', v.id),
       COALESCE(NULLIF(CASE WHEN SUBSTRING(v.causale_versamento, 1, 3) = '01 '
                             AND SUBSTRING(v.causale_versamento, 4) REGEXP '^[A-Za-z0-9+/]+={0,2}$'
                             AND MOD(LENGTH(SUBSTRING(v.causale_versamento, 4)), 4) = 0
                            THEN CONVERT(CONVERT(FROM_BASE64(SUBSTRING(v.causale_versamento, 4)) USING utf8mb4) USING latin1)
                       END, ''), v.cod_versamento_ente),
       v.id_dominio,
       v.id_applicazione,
       v.id_uo,
       v.data_creazione,
       v.data_ora_ultimo_aggiornamento
  FROM versamenti v
 WHERE v.id_documento IS NULL
   AND NOT EXISTS (SELECT 1 FROM migrazione_v3_scarti s WHERE s.id_versamento = v.id);

UPDATE versamenti v
  JOIN documenti d
    ON d.cod_documento = CONCAT('MIGR-', v.id)
   AND d.id_applicazione = v.id_applicazione
   AND d.id_dominio = v.id_dominio
   SET v.id_documento = d.id
 WHERE v.id_documento IS NULL
   AND NOT EXISTS (SELECT 1 FROM migrazione_v3_scarti s WHERE s.id_versamento = v.id);

INSERT INTO migrazione_v3_scarti (id_documento, id_versamento, motivo, dettaglio)
SELECT v.id_documento, v.id, 'CAUSALE_NON_DECODIFICABILE', SUBSTRING(v.causale_versamento, 1, 255)
  FROM versamenti v
  JOIN documenti d ON d.id = v.id_documento
 WHERE d.cod_documento = CONCAT('MIGR-', v.id)
   AND v.causale_versamento IS NOT NULL
   AND NULLIF(CASE WHEN SUBSTRING(v.causale_versamento, 1, 3) = '01 '
                  AND SUBSTRING(v.causale_versamento, 4) REGEXP '^[A-Za-z0-9+/]+={0,2}$'
                  AND MOD(LENGTH(SUBSTRING(v.causale_versamento, 4)), 4) = 0
                 THEN CONVERT(CONVERT(FROM_BASE64(SUBSTRING(v.causale_versamento, 4)) USING utf8mb4) USING latin1)
            END, '') IS NULL;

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
	n BIGINT AUTO_INCREMENT,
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
	id_opzione BIGINT,
	CONSTRAINT pk_gp_mig_gruppi PRIMARY KEY (n)
)ENGINE INNODB CHARACTER SET latin1 COLLATE latin1_general_cs;

INSERT INTO gp_mig_gruppi (id_documento, chiave, primo_versamento, cod_rate, tipologia, stato, gia_migrato)
SELECT c.id_documento, c.chiave, c.primo_versamento, c.cod_rate,
       CASE WHEN c.n_null = c.totale THEN 'SOLUZIONE_UNICA'
            WHEN c.n_numerico = c.totale AND c.n_numerico_distinti = c.totale THEN 'PIANO_RATEALE'
            WHEN c.n_soglia = c.totale AND c.n_soglia_distinti = c.totale THEN 'SOGLIE'
       END,
       CASE WHEN c.n_annullato = c.totale THEN 'ANNULLATA'
            WHEN c.n_altro > 0 THEN 'ATTIVATA'
            ELSE 'DISPONIBILE'
       END,
       CASE WHEN EXISTS (SELECT 1 FROM pd_debitori pd JOIN debitori d ON d.id = pd.id_debitore
                          WHERE pd.id_documento = c.id_documento AND UPPER(d.identificativo) = c.chiave)
            THEN 1 ELSE 0 END
  FROM (SELECT v.id_documento, UPPER(v.debitore_identificativo) AS chiave,
               MIN(v.id) AS primo_versamento,
               COUNT(*) AS totale,
               SUM(CASE WHEN v.cod_rata IS NULL THEN 1 ELSE 0 END) AS n_null,
               SUM(CASE WHEN v.cod_rata REGEXP '^[1-9][0-9]*$' THEN 1 ELSE 0 END) AS n_numerico,
               COUNT(DISTINCT CASE WHEN v.cod_rata REGEXP '^[1-9][0-9]*$' THEN CAST(v.cod_rata AS UNSIGNED) END) AS n_numerico_distinti,
               SUM(CASE WHEN v.cod_rata REGEXP '^(ENTRO[0-9]+|OLTRE[0-9]+|RIDOTTO|SCONTATO)$' THEN 1 ELSE 0 END) AS n_soglia,
               COUNT(DISTINCT CASE WHEN v.cod_rata REGEXP '^(ENTRO[0-9]+|OLTRE[0-9]+|RIDOTTO|SCONTATO)$' THEN v.cod_rata END) AS n_soglia_distinti,
               SUM(CASE WHEN v.stato_versamento = 'ANNULLATO' THEN 1 ELSE 0 END) AS n_annullato,
               SUM(CASE WHEN v.stato_versamento NOT IN ('NON_ESEGUITO', 'ANNULLATO') THEN 1 ELSE 0 END) AS n_altro,
               SUBSTRING(GROUP_CONCAT(COALESCE(v.cod_rata, 'NULL') ORDER BY v.id SEPARATOR ','), 1, 200) AS cod_rate
          FROM versamenti v
         WHERE v.id_documento IS NOT NULL
           AND v.id_opzione_pagamento IS NULL
           AND COALESCE(TRIM(v.debitore_identificativo), '') <> ''
         GROUP BY v.id_documento, UPPER(v.debitore_identificativo)) c
 ORDER BY c.id_documento, c.primo_versamento;

INSERT INTO migrazione_v3_scarti (id_documento, id_versamento, motivo, dettaglio)
SELECT g.id_documento, g.primo_versamento, 'COD_RATA_ANOMALO', SUBSTRING(CONCAT(g.chiave, ': ', g.cod_rate), 1, 255)
  FROM gp_mig_gruppi g
 WHERE g.tipologia IS NULL;

-- Versamenti aggiunti da v2 a un debitore gia' migrato: la migrazione non li
-- collega, perche' non e' certo a quale opzione del debitore appartengano.
-- Lo fa, quando e' chiaro, il passo R1 di migrazione/riallineamento-v3.sql;
-- gli altri si segnalano.
INSERT INTO migrazione_v3_scarti (id_documento, id_versamento, motivo, dettaglio)
SELECT g.id_documento, g.primo_versamento, 'NON_COLLEGABILE', SUBSTRING(CONCAT(g.chiave, ': ', g.cod_rate), 1, 255)
  FROM gp_mig_gruppi g
 WHERE g.tipologia IS NOT NULL AND g.gia_migrato = 1;

DELETE FROM gp_mig_gruppi WHERE tipologia IS NULL OR gia_migrato = 1;

-- Posizione e id, calcolati in una tabella a parte: MySQL non aggiorna una
-- tabella letta nella stessa istruzione.
CREATE TABLE gp_mig_ordine ENGINE INNODB AS
SELECT g1.n,
       COALESCE((SELECT MAX(pd.posizione) + 1 FROM pd_debitori pd WHERE pd.id_documento = g1.id_documento), 0)
       + (SELECT COUNT(*) FROM gp_mig_gruppi g2
           WHERE g2.id_documento = g1.id_documento AND g2.primo_versamento < g1.primo_versamento) AS posizione,
       (SELECT COUNT(*) FROM gp_mig_gruppi g3 WHERE g3.tipologia <> 'SOGLIE' AND g3.n <= g1.n) AS n_opzione
  FROM gp_mig_gruppi g1;

UPDATE gp_mig_gruppi g
  JOIN gp_mig_ordine o ON o.n = g.n
   SET g.posizione = o.posizione,
       g.id_debitore = (SELECT COALESCE(MAX(id), 0) FROM debitori) + g.n,
       g.id_pd_debitore = (SELECT COALESCE(MAX(id), 0) FROM pd_debitori) + g.n,
       g.id_opzione = CASE WHEN g.tipologia <> 'SOGLIE'
                           THEN (SELECT COALESCE(MAX(id), 0) FROM opzioni_pagamento) + o.n_opzione END;

DROP TABLE gp_mig_ordine;

-- 4. Debitori, dai campi debitore_* del primo versamento del gruppo. Telefono e
-- fax non hanno una colonna di destinazione e restano su versamenti.
-- debitore_tipo e' facoltativo in v2 ma obbligatorio in v3: se manca, G per una
-- partita IVA (11 cifre), F altrimenti.
INSERT INTO debitori (id, tipo, identificativo, anagrafica, indirizzo, civico, cap, localita,
        provincia, nazione, email, cellulare)
SELECT g.id_debitore,
       COALESCE(v.debitore_tipo, CASE WHEN v.debitore_identificativo REGEXP '^[0-9]{11}$' THEN 'G' ELSE 'F' END),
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
SELECT g.id_opzione, UNHEX(REPLACE(UUID(), '-', '')), g.id_pd_debitore, g.tipologia, g.stato, 0, NOW(3), NOW(3)
  FROM gp_mig_gruppi g
 WHERE g.tipologia <> 'SOGLIE';

CREATE TABLE gp_mig_rate ENGINE INNODB AS
SELECT v.id, g.id_opzione,
       CASE WHEN g.tipologia = 'PIANO_RATEALE' THEN CAST(v.cod_rata AS UNSIGNED)
            ELSE (SELECT COUNT(*) FROM versamenti p
                   WHERE p.id_documento = v.id_documento
                     AND p.id_opzione_pagamento IS NULL
                     AND UPPER(p.debitore_identificativo) = g.chiave
                     AND p.id <= v.id)
       END AS numero_rata
  FROM versamenti v
  JOIN gp_mig_gruppi g ON g.id_documento = v.id_documento AND g.chiave = UPPER(v.debitore_identificativo)
 WHERE v.id_opzione_pagamento IS NULL
   AND g.tipologia <> 'SOGLIE';

UPDATE versamenti v
  JOIN gp_mig_rate r ON r.id = v.id
   SET v.id_opzione_pagamento = r.id_opzione,
       v.numero_rata = r.numero_rata;

DROP TABLE gp_mig_rate;

-- 6. Opzioni C: una per versamento, SOLUZIONE_UNICA_ENTRO/_OLTRE con i giorni dal
-- codice, SOLUZIONE_UNICA_RIDOTTO/_SCONTATO senza giorni; numero_rata 1. Lo stato
-- viene dal suo versamento.
CREATE TABLE gp_mig_soglie
(
	n BIGINT AUTO_INCREMENT,
	id_versamento BIGINT NOT NULL,
	id_pd_debitore BIGINT NOT NULL,
	tipologia VARCHAR(35) NOT NULL,
	giorni INT,
	stato VARCHAR(35) NOT NULL,
	id_opzione BIGINT,
	CONSTRAINT pk_gp_mig_soglie PRIMARY KEY (n)
)ENGINE INNODB CHARACTER SET latin1 COLLATE latin1_general_cs;

INSERT INTO gp_mig_soglie (id_versamento, id_pd_debitore, tipologia, giorni, stato)
SELECT v.id, g.id_pd_debitore,
       CASE WHEN v.cod_rata LIKE 'ENTRO%' THEN 'SOLUZIONE_UNICA_ENTRO'
            WHEN v.cod_rata LIKE 'OLTRE%' THEN 'SOLUZIONE_UNICA_OLTRE'
            WHEN v.cod_rata = 'SCONTATO' THEN 'SOLUZIONE_UNICA_SCONTATO'
            ELSE 'SOLUZIONE_UNICA_RIDOTTO'
       END,
       CASE WHEN v.cod_rata LIKE 'ENTRO%' OR v.cod_rata LIKE 'OLTRE%'
            THEN CAST(SUBSTRING(v.cod_rata, 6) AS UNSIGNED)
       END,
       CASE WHEN v.stato_versamento = 'NON_ESEGUITO' THEN 'DISPONIBILE'
            WHEN v.stato_versamento = 'ANNULLATO' THEN 'ANNULLATA'
            ELSE 'ATTIVATA'
       END
  FROM versamenti v
  JOIN gp_mig_gruppi g ON g.id_documento = v.id_documento AND g.chiave = UPPER(v.debitore_identificativo)
 WHERE v.id_opzione_pagamento IS NULL
   AND g.tipologia = 'SOGLIE'
 ORDER BY v.id;

UPDATE gp_mig_soglie s
   SET s.id_opzione = (SELECT COALESCE(MAX(id), 0) FROM opzioni_pagamento) + s.n;

INSERT INTO opzioni_pagamento (id, id_opzione_pagamento, id_pd_debitore, tipologia, giorni, stato, versione,
        data_creazione, data_ultimo_aggiornamento)
SELECT s.id_opzione, UNHEX(REPLACE(UUID(), '-', '')), s.id_pd_debitore, s.tipologia, s.giorni, s.stato, 0, NOW(3), NOW(3)
  FROM gp_mig_soglie s;

UPDATE versamenti v
  JOIN gp_mig_soglie s ON s.id_versamento = v.id
   SET v.id_opzione_pagamento = s.id_opzione,
       v.numero_rata = 1;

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
UPDATE documenti d
  JOIN (SELECT v.id_documento,
               MIN(v.data_creazione) AS data_creazione,
               MAX(v.data_ora_ultimo_aggiornamento) AS data_ultimo_aggiornamento
          FROM versamenti v
         WHERE v.id_documento IS NOT NULL
         GROUP BY v.id_documento) x ON x.id_documento = d.id
   SET d.data_creazione = x.data_creazione,
       d.data_ultimo_aggiornamento = x.data_ultimo_aggiornamento
 WHERE d.data_creazione = '1970-01-01 00:00:00';

UPDATE documenti d
  JOIN (SELECT v.id_documento, MAX(v.id_uo) AS id_uo
          FROM versamenti v
         WHERE v.id_documento IS NOT NULL
         GROUP BY v.id_documento
        HAVING COUNT(v.id_uo) = COUNT(*) AND COUNT(DISTINCT v.id_uo) = 1) x ON x.id_documento = d.id
   SET d.id_unita_operativa = x.id_uo
 WHERE d.id_unita_operativa IS NULL;

INSERT INTO migrazione_v3_scarti (id_documento, motivo, dettaglio)
SELECT v.id_documento, 'UO_DISCORDANTE',
       SUBSTRING(CONCAT(COUNT(*), ' versamenti, ', COUNT(v.id_uo), ' con UO: ',
                        COALESCE(GROUP_CONCAT(DISTINCT v.id_uo ORDER BY v.id_uo SEPARATOR ','), '')), 1, 255)
  FROM versamenti v
  JOIN documenti d ON d.id = v.id_documento
 WHERE d.id_unita_operativa IS NULL
 GROUP BY v.id_documento
HAVING COUNT(DISTINCT v.id_uo) > 1
    OR (COUNT(v.id_uo) > 0 AND COUNT(v.id_uo) < COUNT(*));

UPDATE documenti d
  JOIN (SELECT v.id_documento, CAST(MAX(v.data_pubblicazione) AS DATE) AS data_pubblicazione
          FROM versamenti v
         WHERE v.id_documento IN (SELECT g.id_documento FROM gp_mig_gruppi g)
         GROUP BY v.id_documento
        HAVING MAX(v.data_pubblicazione) IS NOT NULL) x ON x.id_documento = d.id
   SET d.data_pubblicazione = x.data_pubblicazione
 WHERE d.data_pubblicazione IS NULL;

DROP TABLE gp_mig_gruppi;
DROP TABLE gp_mig_soglie;

-- 8. Mutua esclusione sull'intera posizione: le opzioni DISPONIBILI di una
-- posizione che ne ha una ATTIVATA, di qualunque suo debitore, non sono piu'
-- praticabili e diventano ANNULLATA, insieme ai loro versamenti, come fa
-- PosizioneDebitoriaService.attiva() della libreria. Vale su tutta la tabella, non
-- solo sulle righe appena migrate. Due opzioni ATTIVATA nella stessa posizione si
-- lasciano come sono. Prima i versamenti: dopo, le opzioni da annullare non
-- sarebbero piu' riconoscibili. La tabella derivata serve perche' MySQL non
-- aggiorna una tabella letta nella sottoquery.
UPDATE versamenti v
   SET v.stato_versamento = 'ANNULLATO',
       v.data_ora_ultimo_aggiornamento = NOW(3)
 WHERE v.stato_versamento = 'NON_ESEGUITO'
   AND v.id_opzione_pagamento IN (
       SELECT op.id FROM opzioni_pagamento op
         JOIN pd_debitori pd ON pd.id = op.id_pd_debitore
        WHERE op.stato = 'DISPONIBILE'
          AND EXISTS (SELECT 1 FROM opzioni_pagamento altra
                        JOIN pd_debitori pd_altra ON pd_altra.id = altra.id_pd_debitore
                       WHERE pd_altra.id_documento = pd.id_documento
                         AND altra.stato = 'ATTIVATA'));

UPDATE opzioni_pagamento
   SET stato = 'ANNULLATA',
       data_ultimo_aggiornamento = NOW(3)
 WHERE id IN (SELECT id FROM (
       SELECT op.id FROM opzioni_pagamento op
         JOIN pd_debitori pd ON pd.id = op.id_pd_debitore
        WHERE op.stato = 'DISPONIBILE'
          AND EXISTS (SELECT 1 FROM opzioni_pagamento altra
                        JOIN pd_debitori pd_altra ON pd_altra.id = altra.id_pd_debitore
                       WHERE pd_altra.id_documento = pd.id_documento
                         AND altra.stato = 'ATTIVATA')) da_annullare);

-- Data di ultimo aggiornamento delle posizioni, solo in avanti: la piu' recente
-- tra quella del documento e quelle dei suoi versamenti. L'annullamento qui sopra
-- modifica i versamenti, e il core v2, fino al passaggio a v3, li aggiorna senza
-- toccare il documento.
UPDATE documenti d
  JOIN (SELECT v.id_documento, MAX(v.data_ora_ultimo_aggiornamento) AS massima
          FROM versamenti v
         WHERE v.id_documento IS NOT NULL
         GROUP BY v.id_documento) x ON x.id_documento = d.id
   SET d.data_ultimo_aggiornamento = x.massima
 WHERE x.massima > d.data_ultimo_aggiornamento;

-- 9. Debitori senza opzioni di pagamento: non dovrebbero esistere, se compaiono
-- derivano da dati scritti fuori dalla migrazione e vanno completati a mano.
INSERT INTO migrazione_v3_scarti (id_documento, motivo, dettaglio)
SELECT pd.id_documento, 'DEBITORE_SENZA_OPZIONI', d.identificativo
  FROM pd_debitori pd
  JOIN debitori d ON d.id = pd.id_debitore
 WHERE pd.data_rimozione IS NULL
   AND NOT EXISTS (SELECT 1 FROM opzioni_pagamento op WHERE op.id_pd_debitore = pd.id);

-- Riepilogo dei casi da controllare, per motivo. Il dettaglio e' in
-- migrazione_v3_scarti.
SELECT CONCAT('migrazione_v3_scarti: ', COUNT(*), ' casi ', motivo) AS riepilogo
  FROM migrazione_v3_scarti
 GROUP BY motivo
 ORDER BY motivo;
