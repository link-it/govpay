-- 3.11.0

-- Issue #901: modello v3 delle posizioni debitorie di govpay-common-pendenze.
-- Nuove colonne su documenti e versamenti, nuove tabelle debitori, pd_debitori
-- e opzioni_pagamento (govpay-common-pendenze#26: ogni debitore della posizione
-- ha le proprie opzioni di pagamento). Le colonne NOT NULL mantengono il DEFAULT
-- anche dopo la patch, come in gov_pay.sql: il core v2 continua a inserire righe
-- in documenti e versamenti senza conoscerle.
-- Va eseguita con WHENEVER SQLERROR EXIT FAILURE, per fermarsi al primo errore.
-- Oracle non supporta IF NOT EXISTS: ogni statement e' in un blocco PL/SQL che
-- ignora il solo errore dell'oggetto gia' presente, come nella 3.10.0:
-- ORA-01430 colonna, ORA-00955 nome gia' in uso, ORA-02275 e ORA-02264 vincolo,
-- ORA-01451 colonna gia' nullable.

-- documenti.descrizione da 255 a 1024 caratteri, come causale_versamento:
-- govpay-common-pendenze vi riporta la causale intera dei versamenti migrati
-- senza documento.
-- Ripetere il MODIFY su una colonna gia' a 1024 non da' errore. v_versamenti,
-- che legge la colonna, viene ricompilata in coda alla patch.
ALTER TABLE documenti MODIFY (descrizione VARCHAR2(1024 CHAR));

-- Colonne della posizione debitoria. id_unita_operativa non ha FK verso uo,
-- come nella libreria.
DECLARE
    TYPE t_colonne IS TABLE OF VARCHAR2(200);
    colonne t_colonne := t_colonne(
        'id_unita_operativa NUMBER',
        'data_pubblicazione DATE',
        'data_ultima_modifica_aca TIMESTAMP',
        'data_ultima_comunicazione_aca TIMESTAMP',
        'data_creazione TIMESTAMP DEFAULT TIMESTAMP ''1970-01-01 00:00:00'' NOT NULL',
        'data_ultimo_aggiornamento TIMESTAMP DEFAULT TIMESTAMP ''1970-01-01 00:00:00'' NOT NULL',
        'versione NUMBER DEFAULT 0 NOT NULL',
        -- link-it/govpay-common-pendenze#14: posizione debitoria anomala
        'anomalo NUMBER DEFAULT 0 NOT NULL',
        'descrizione_stato VARCHAR2(255 CHAR)');
BEGIN
    FOR i IN 1 .. colonne.COUNT LOOP
        BEGIN
            EXECUTE IMMEDIATE 'ALTER TABLE documenti ADD ' || colonne(i);
        EXCEPTION
            WHEN OTHERS THEN
                IF SQLCODE != -1430 THEN
                    RAISE;
                END IF;
        END;
    END LOOP;
END;
/

-- data_creazione e data_ultimo_aggiornamento nascono con il valore 1970-01-01 sulle
-- righe esistenti: la migrazione dei dati in coda sostituisce solo quello, con le
-- date dei versamenti. Il DEFAULT diventa poi CURRENT_TIMESTAMP, come in
-- gov_pay.sql, per i documenti che il core v2 crea dopo l'aggiornamento.
ALTER TABLE documenti MODIFY (data_creazione DEFAULT CURRENT_TIMESTAMP, data_ultimo_aggiornamento DEFAULT CURRENT_TIMESTAMP);

BEGIN
    EXECUTE IMMEDIATE 'CREATE INDEX idx_doc_app_data_creaz ON documenti (id_applicazione,data_creazione,id)';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -955 THEN
            RAISE;
        END IF;
END;
/

-- Debitori della posizione debitoria (govpay-common-pendenze#26): in debitori
-- l'anagrafica, una riga per ogni legame con una posizione; in pd_debitori il
-- legame, con l'ordine del debitore nella posizione e la data della sua
-- rimozione logica. Le opzioni di pagamento appartengono al debitore.
BEGIN
    EXECUTE IMMEDIATE 'CREATE SEQUENCE seq_debitori MINVALUE 1 MAXVALUE 9223372036854775807 START WITH 1 INCREMENT BY 1 CACHE 2 NOCYCLE';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -955 THEN
            RAISE;
        END IF;
END;
/

BEGIN
    EXECUTE IMMEDIATE '
CREATE TABLE debitori
(
	tipo VARCHAR2(1 CHAR) NOT NULL,
	identificativo VARCHAR2(35 CHAR) NOT NULL,
	anagrafica VARCHAR2(70 CHAR),
	indirizzo VARCHAR2(70 CHAR),
	civico VARCHAR2(16 CHAR),
	cap VARCHAR2(16 CHAR),
	localita VARCHAR2(35 CHAR),
	provincia VARCHAR2(35 CHAR),
	nazione VARCHAR2(2 CHAR),
	email VARCHAR2(256 CHAR),
	cellulare VARCHAR2(35 CHAR),
	id NUMBER NOT NULL,
	CONSTRAINT pk_debitori PRIMARY KEY (id)
)';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -955 THEN
            RAISE;
        END IF;
END;
/

BEGIN
    EXECUTE IMMEDIATE 'CREATE INDEX idx_deb_identificativo ON debitori (identificativo)';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -955 THEN
            RAISE;
        END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_debitori
BEFORE
insert on debitori
for each row
begin
   IF (:new.id IS NULL) THEN
      SELECT seq_debitori.nextval INTO :new.id
                FROM DUAL;
   END IF;
end;
/

BEGIN
    EXECUTE IMMEDIATE 'CREATE SEQUENCE seq_pd_debitori MINVALUE 1 MAXVALUE 9223372036854775807 START WITH 1 INCREMENT BY 1 CACHE 2 NOCYCLE';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -955 THEN
            RAISE;
        END IF;
END;
/

BEGIN
    EXECUTE IMMEDIATE '
CREATE TABLE pd_debitori
(
	posizione NUMBER NOT NULL,
	data_rimozione TIMESTAMP,
	id NUMBER NOT NULL,
	id_documento NUMBER NOT NULL,
	id_debitore NUMBER NOT NULL,
	CONSTRAINT unique_pd_debitori_1 UNIQUE (id_documento,id_debitore),
	CONSTRAINT fk_pdd_id_documento FOREIGN KEY (id_documento) REFERENCES documenti(id),
	CONSTRAINT fk_pdd_id_debitore FOREIGN KEY (id_debitore) REFERENCES debitori(id),
	CONSTRAINT pk_pd_debitori PRIMARY KEY (id)
)';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -955 THEN
            RAISE;
        END IF;
END;
/

BEGIN
    EXECUTE IMMEDIATE 'CREATE INDEX idx_pdd_id_debitore ON pd_debitori (id_debitore)';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -955 THEN
            RAISE;
        END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_pd_debitori
BEFORE
insert on pd_debitori
for each row
begin
   IF (:new.id IS NULL) THEN
      SELECT seq_pd_debitori.nextval INTO :new.id
                FROM DUAL;
   END IF;
end;
/

-- Opzioni di pagamento dei debitori della posizione debitoria.
BEGIN
    EXECUTE IMMEDIATE 'CREATE SEQUENCE seq_opzioni_pagamento MINVALUE 1 MAXVALUE 9223372036854775807 START WITH 1 INCREMENT BY 1 CACHE 2 NOCYCLE';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -955 THEN
            RAISE;
        END IF;
END;
/

BEGIN
    EXECUTE IMMEDIATE '
CREATE TABLE opzioni_pagamento
(
	id_opzione_pagamento RAW(16) NOT NULL,
	tipologia VARCHAR2(35 CHAR) NOT NULL,
	giorni NUMBER,
	stato VARCHAR2(35 CHAR) NOT NULL,
	data_inizio_validita DATE,
	data_scadenza DATE,
	data_creazione TIMESTAMP NOT NULL,
	data_ultimo_aggiornamento TIMESTAMP NOT NULL,
	versione NUMBER NOT NULL,
	id NUMBER NOT NULL,
	id_pd_debitore NUMBER NOT NULL,
	CONSTRAINT unique_opzioni_pagamento_1 UNIQUE (id_opzione_pagamento),
	CONSTRAINT fk_opz_id_pd_debitore FOREIGN KEY (id_pd_debitore) REFERENCES pd_debitori(id),
	CONSTRAINT pk_opzioni_pagamento PRIMARY KEY (id)
)';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -955 THEN
            RAISE;
        END IF;
END;
/

BEGIN
    EXECUTE IMMEDIATE 'CREATE INDEX idx_opz_id_pd_debitore ON opzioni_pagamento (id_pd_debitore)';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -955 THEN
            RAISE;
        END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_opzioni_pagamento
BEFORE
insert on opzioni_pagamento
for each row
begin
   IF (:new.id IS NULL) THEN
      SELECT seq_opzioni_pagamento.nextval INTO :new.id
                FROM DUAL;
   END IF;
end;
/

-- Collegamento della pendenza all'opzione di pagamento. Le righe create dalle
-- API v2 restano senza opzione, con numero_rata al valore di DEFAULT.
BEGIN
    EXECUTE IMMEDIATE 'ALTER TABLE versamenti ADD numero_rata NUMBER DEFAULT -1 NOT NULL';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -1430 THEN
            RAISE;
        END IF;
END;
/

BEGIN
    EXECUTE IMMEDIATE 'ALTER TABLE versamenti ADD id_opzione_pagamento NUMBER';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -1430 THEN
            RAISE;
        END IF;
END;
/

BEGIN
    EXECUTE IMMEDIATE 'ALTER TABLE versamenti ADD CONSTRAINT fk_vrs_id_opzione_pagamento FOREIGN KEY (id_opzione_pagamento) REFERENCES opzioni_pagamento(id)';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE NOT IN (-2275, -2264) THEN
            RAISE;
        END IF;
END;
/

BEGIN
    EXECUTE IMMEDIATE 'CREATE INDEX idx_vrs_id_opz_pagamento ON versamenti (id_opzione_pagamento)';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -955 THEN
            RAISE;
        END IF;
END;
/

-- govpay-pafornode-api#6: la riga rpt nasce solo all'arrivo della ricevuta,
-- anche per uno IUV che GovPay non conosce (stazione in broadcast). In quel
-- caso id_versamento resta NULL e id_applicazione riporta l'applicazione
-- ricavata dal dominio; per le ricevute con pendenza resta NULL.
-- Nessuna FK su rpt, come per id_versamento: gov_pay.sql le toglie per le
-- prestazioni.
BEGIN
    EXECUTE IMMEDIATE 'ALTER TABLE rpt MODIFY (id_versamento NULL)';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -1451 THEN
            RAISE;
        END IF;
END;
/

BEGIN
    EXECUTE IMMEDIATE 'ALTER TABLE rpt ADD id_applicazione NUMBER';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -1430 THEN
            RAISE;
        END IF;
END;
/

-- govpay-pendenze-api#13: l'ente consente il pagamento degli avvisi dal proprio
-- sito. govpay-pendenze-api lo riporta nella stampa degli avvisi, con la frase
-- "oppure sul sito di <ente>" della specifica pagoPA. Gli enti esistenti hanno
-- false, la variante senza sito, finche' non vengono configurati. Il DEFAULT
-- resta dopo la patch, come in gov_pay.sql: chi inserisce domini senza
-- conoscere la colonna continua a funzionare.
BEGIN
    EXECUTE IMMEDIATE 'ALTER TABLE domini ADD pagamento_sito NUMBER DEFAULT 0 NOT NULL';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -1430 THEN
            RAISE;
        END IF;
END;
/

-- Gli ALTER TABLE su documenti, versamenti e rpt invalidano le viste che le
-- leggono. Oracle le ricompilerebbe al primo accesso; ricompilarle qui lascia
-- lo schema aggiornato tutto VALID, come uno installato da zero, e fa emergere
-- subito un eventuale errore di compilazione. compile_all FALSE: solo gli
-- oggetti invalidi.
BEGIN
    DBMS_UTILITY.compile_schema(schema => USER, compile_all => FALSE);
END;
/

COMMIT;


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
-- rileggerle.
-- Richiede Oracle 12.2 o successivo (LISTAGG ... ON OVERFLOW TRUNCATE).

-- Casi dell'ultima esecuzione. Non e' in gov_pay.sql: si elimina a bonifica
-- conclusa, con DROP TABLE migrazione_v3_scarti.
BEGIN
    EXECUTE IMMEDIATE '
CREATE TABLE migrazione_v3_scarti
(
	id_documento NUMBER,
	id_versamento NUMBER,
	motivo VARCHAR2(35 CHAR) NOT NULL,
	dettaglio VARCHAR2(255 CHAR),
	data TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL
)';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -955 THEN
            RAISE;
        END IF;
END;
/

DELETE FROM migrazione_v3_scarti;

BEGIN
    FOR t IN (SELECT table_name FROM user_tables
               WHERE table_name IN ('GP_MIG_GRUPPI', 'GP_MIG_SOGLIE')) LOOP
        EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name;
    END LOOP;
END;
/

-- 1. Versamenti senza documento. In v3 ogni pendenza appartiene a una posizione
-- debitoria: per ciascuno si crea un documento 'MIGR-' || id del versamento, con
-- la causale come descrizione e la UO e le date del versamento. La causale v2 e'
-- '01 ' || base64(UTF-8), come la scrive Versamento.CausaleSemplice: la validita'
-- del base64 si controlla prima, perche' la decodifica di un testo non valido
-- interromperebbe la patch.
-- Se la causale manca o non si decodifica (i formati '02' e '03' non sono piu'
-- prodotti da nessun percorso di scrittura) la descrizione e' il codice della
-- pendenza; una causale presente ma non decodificabile si segnala. Si scartano i
-- versamenti il cui codice e' gia' usato da un documento della stessa
-- applicazione e dello stesso dominio.
INSERT INTO migrazione_v3_scarti (id_versamento, motivo, dettaglio)
SELECT v.id, 'COLLISIONE_COD_DOCUMENTO', 'MIGR-' || v.id
  FROM versamenti v
 WHERE v.id_documento IS NULL
   AND EXISTS (SELECT 1 FROM documenti d
                WHERE d.cod_documento = 'MIGR-' || v.id
                  AND d.id_applicazione = v.id_applicazione
                  AND d.id_dominio = v.id_dominio);

INSERT INTO documenti (cod_documento, descrizione, id_dominio, id_applicazione, id_unita_operativa,
        data_creazione, data_ultimo_aggiornamento)
SELECT 'MIGR-' || v.id,
       NVL(CASE WHEN SUBSTR(v.causale_versamento, 1, 3) = '01 '
                 AND REGEXP_LIKE(SUBSTR(v.causale_versamento, 4), '^[A-Za-z0-9+/]+={0,2}$')
                 AND MOD(LENGTH(SUBSTR(v.causale_versamento, 4)), 4) = 0
                THEN UTL_I18N.RAW_TO_CHAR(
                         UTL_ENCODE.BASE64_DECODE(UTL_RAW.CAST_TO_RAW(SUBSTR(v.causale_versamento, 4))),
                         'AL32UTF8')
           END, v.cod_versamento_ente),
       v.id_dominio,
       v.id_applicazione,
       v.id_uo,
       v.data_creazione,
       v.data_ora_ultimo_aggiornamento
  FROM versamenti v
 WHERE v.id_documento IS NULL
   AND NOT EXISTS (SELECT 1 FROM migrazione_v3_scarti s WHERE s.id_versamento = v.id);

UPDATE versamenti v
   SET v.id_documento = (SELECT d.id FROM documenti d
                          WHERE d.cod_documento = 'MIGR-' || v.id
                            AND d.id_applicazione = v.id_applicazione
                            AND d.id_dominio = v.id_dominio)
 WHERE v.id_documento IS NULL
   AND NOT EXISTS (SELECT 1 FROM migrazione_v3_scarti s WHERE s.id_versamento = v.id);

INSERT INTO migrazione_v3_scarti (id_documento, id_versamento, motivo, dettaglio)
SELECT v.id_documento, v.id, 'CAUSALE_NON_DECODIFICABILE', SUBSTR(v.causale_versamento, 1, 255)
  FROM versamenti v
  JOIN documenti d ON d.id = v.id_documento
 WHERE d.cod_documento = 'MIGR-' || v.id
   AND v.causale_versamento IS NOT NULL
   AND (SUBSTR(v.causale_versamento, 1, 3) <> '01 '
        OR NOT REGEXP_LIKE(SUBSTR(v.causale_versamento, 4), '^[A-Za-z0-9+/]+={0,2}$')
        OR MOD(LENGTH(SUBSTR(v.causale_versamento, 4)), 4) <> 0);

-- 2. Versamenti senza identificativo del debitore: non si puo' creare il
-- debitore, restano fuori dalla migrazione. Per Oracle la stringa vuota e' NULL.
INSERT INTO migrazione_v3_scarti (id_documento, id_versamento, motivo)
SELECT v.id_documento, v.id, 'DEBITORE_ASSENTE'
  FROM versamenti v
 WHERE v.id_documento IS NOT NULL
   AND v.id_opzione_pagamento IS NULL
   AND TRIM(v.debitore_identificativo) IS NULL;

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
CREATE TABLE gp_mig_gruppi AS
SELECT c.id_documento, c.chiave, c.primo_versamento, c.cod_rate,
       CAST(CASE WHEN c.n_null = c.totale THEN 'SOLUZIONE_UNICA'
                 WHEN c.n_numerico = c.totale AND c.n_numerico_distinti = c.totale THEN 'PIANO_RATEALE'
                 WHEN c.n_soglia = c.totale AND c.n_soglia_distinti = c.totale THEN 'SOGLIE'
            END AS VARCHAR2(35 CHAR)) AS tipologia,
       CAST(CASE WHEN c.n_annullato = c.totale THEN 'ANNULLATA'
                 WHEN c.n_altro > 0 THEN 'ATTIVATA'
                 ELSE 'DISPONIBILE'
            END AS VARCHAR2(35 CHAR)) AS stato,
       CASE WHEN EXISTS (SELECT 1 FROM pd_debitori pd JOIN debitori d ON d.id = pd.id_debitore
                          WHERE pd.id_documento = c.id_documento AND UPPER(d.identificativo) = c.chiave)
            THEN 1 ELSE 0 END AS gia_migrato,
       CAST(NULL AS NUMBER) AS posizione,
       CAST(NULL AS NUMBER) AS id_debitore,
       CAST(NULL AS NUMBER) AS id_pd_debitore,
       CAST(NULL AS NUMBER) AS id_opzione
  FROM (SELECT v.id_documento, UPPER(v.debitore_identificativo) AS chiave,
               MIN(v.id) AS primo_versamento,
               COUNT(*) AS totale,
               SUM(CASE WHEN v.cod_rata IS NULL THEN 1 ELSE 0 END) AS n_null,
               SUM(CASE WHEN REGEXP_LIKE(v.cod_rata, '^[1-9][0-9]*$') THEN 1 ELSE 0 END) AS n_numerico,
               COUNT(DISTINCT CASE WHEN REGEXP_LIKE(v.cod_rata, '^[1-9][0-9]*$') THEN TO_NUMBER(v.cod_rata) END) AS n_numerico_distinti,
               SUM(CASE WHEN REGEXP_LIKE(v.cod_rata, '^(ENTRO[0-9]+|OLTRE[0-9]+|RIDOTTO|SCONTATO)$') THEN 1 ELSE 0 END) AS n_soglia,
               COUNT(DISTINCT CASE WHEN REGEXP_LIKE(v.cod_rata, '^(ENTRO[0-9]+|OLTRE[0-9]+|RIDOTTO|SCONTATO)$') THEN v.cod_rata END) AS n_soglia_distinti,
               SUM(CASE WHEN v.stato_versamento = 'ANNULLATO' THEN 1 ELSE 0 END) AS n_annullato,
               SUM(CASE WHEN v.stato_versamento NOT IN ('NON_ESEGUITO', 'ANNULLATO') THEN 1 ELSE 0 END) AS n_altro,
               SUBSTR(LISTAGG(NVL(v.cod_rata, 'NULL'), ',' ON OVERFLOW TRUNCATE) WITHIN GROUP (ORDER BY v.id), 1, 200) AS cod_rate
          FROM versamenti v
         WHERE v.id_documento IS NOT NULL
           AND v.id_opzione_pagamento IS NULL
           AND TRIM(v.debitore_identificativo) IS NOT NULL
         GROUP BY v.id_documento, UPPER(v.debitore_identificativo)) c;

INSERT INTO migrazione_v3_scarti (id_documento, id_versamento, motivo, dettaglio)
SELECT g.id_documento, g.primo_versamento, 'COD_RATA_ANOMALO', SUBSTR(g.chiave || ': ' || g.cod_rate, 1, 255)
  FROM gp_mig_gruppi g
 WHERE g.tipologia IS NULL;

-- Versamenti aggiunti da v2 a un debitore gia' migrato: la migrazione non li
-- collega, perche' non e' certo a quale opzione del debitore appartengano.
-- Lo fa, quando e' chiaro, il passo R1 di migrazione/riallineamento-v3.sql;
-- gli altri si segnalano.
INSERT INTO migrazione_v3_scarti (id_documento, id_versamento, motivo, dettaglio)
SELECT g.id_documento, g.primo_versamento, 'NON_COLLEGABILE', SUBSTR(g.chiave || ': ' || g.cod_rate, 1, 255)
  FROM gp_mig_gruppi g
 WHERE g.tipologia IS NOT NULL AND g.gia_migrato = 1;

DELETE FROM gp_mig_gruppi WHERE tipologia IS NULL OR gia_migrato = 1;

MERGE INTO gp_mig_gruppi g
USING (SELECT id_documento, chiave,
              NVL((SELECT MAX(pd.posizione) + 1 FROM pd_debitori pd WHERE pd.id_documento = x.id_documento), 0)
              + ROW_NUMBER() OVER (PARTITION BY id_documento ORDER BY primo_versamento) - 1 AS posizione
         FROM gp_mig_gruppi x) o
   ON (o.id_documento = g.id_documento AND o.chiave = g.chiave)
 WHEN MATCHED THEN UPDATE SET g.posizione = o.posizione;

UPDATE gp_mig_gruppi
   SET id_debitore = seq_debitori.NEXTVAL,
       id_pd_debitore = seq_pd_debitori.NEXTVAL;

UPDATE gp_mig_gruppi
   SET id_opzione = seq_opzioni_pagamento.NEXTVAL
 WHERE tipologia <> 'SOGLIE';

-- 4. Debitori, dai campi debitore_* del primo versamento del gruppo. Telefono e
-- fax non hanno una colonna di destinazione e restano su versamenti.
-- debitore_tipo e' facoltativo in v2 ma obbligatorio in v3: se manca, G per una
-- partita IVA (11 cifre), F altrimenti.
INSERT INTO debitori (id, tipo, identificativo, anagrafica, indirizzo, civico, cap, localita,
        provincia, nazione, email, cellulare)
SELECT g.id_debitore,
       NVL(v.debitore_tipo, CASE WHEN REGEXP_LIKE(v.debitore_identificativo, '^[0-9]{11}$') THEN 'G' ELSE 'F' END),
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
SELECT g.id_opzione, SYS_GUID(), g.id_pd_debitore, g.tipologia, g.stato, 0, SYSTIMESTAMP, SYSTIMESTAMP
  FROM gp_mig_gruppi g
 WHERE g.tipologia <> 'SOGLIE';

MERGE INTO versamenti v
USING (SELECT c.id, g.id_opzione,
              CASE WHEN g.tipologia = 'PIANO_RATEALE' THEN TO_NUMBER(c.cod_rata)
                   ELSE ROW_NUMBER() OVER (PARTITION BY c.id_documento, UPPER(c.debitore_identificativo) ORDER BY c.id)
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
CREATE TABLE gp_mig_soglie AS
SELECT c.id AS id_versamento, g.id_pd_debitore,
       CAST(CASE WHEN c.cod_rata LIKE 'ENTRO%' THEN 'SOLUZIONE_UNICA_ENTRO'
                 WHEN c.cod_rata LIKE 'OLTRE%' THEN 'SOLUZIONE_UNICA_OLTRE'
                 WHEN c.cod_rata = 'SCONTATO' THEN 'SOLUZIONE_UNICA_SCONTATO'
                 ELSE 'SOLUZIONE_UNICA_RIDOTTO'
            END AS VARCHAR2(35 CHAR)) AS tipologia,
       CASE WHEN c.cod_rata LIKE 'ENTRO%' OR c.cod_rata LIKE 'OLTRE%'
            THEN TO_NUMBER(SUBSTR(c.cod_rata, 6))
       END AS giorni,
       CAST(CASE WHEN c.stato_versamento = 'NON_ESEGUITO' THEN 'DISPONIBILE'
                 WHEN c.stato_versamento = 'ANNULLATO' THEN 'ANNULLATA'
                 ELSE 'ATTIVATA'
            END AS VARCHAR2(35 CHAR)) AS stato,
       CAST(NULL AS NUMBER) AS id_opzione
  FROM versamenti c
  JOIN gp_mig_gruppi g ON g.id_documento = c.id_documento AND g.chiave = UPPER(c.debitore_identificativo)
 WHERE c.id_opzione_pagamento IS NULL
   AND g.tipologia = 'SOGLIE';

UPDATE gp_mig_soglie SET id_opzione = seq_opzioni_pagamento.NEXTVAL;

INSERT INTO opzioni_pagamento (id, id_opzione_pagamento, id_pd_debitore, tipologia, giorni, stato, versione,
        data_creazione, data_ultimo_aggiornamento)
SELECT s.id_opzione, SYS_GUID(), s.id_pd_debitore, s.tipologia, s.giorni, s.stato, 0, SYSTIMESTAMP, SYSTIMESTAMP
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
   ON (d.id = x.id_documento)
 WHEN MATCHED THEN UPDATE
  SET d.data_creazione = x.data_creazione,
      d.data_ultimo_aggiornamento = x.data_ultimo_aggiornamento
WHERE d.data_creazione = TIMESTAMP '1970-01-01 00:00:00';

MERGE INTO documenti d
USING (SELECT v.id_documento, MAX(v.id_uo) AS id_uo
         FROM versamenti v
        WHERE v.id_documento IS NOT NULL
        GROUP BY v.id_documento
       HAVING COUNT(v.id_uo) = COUNT(*) AND COUNT(DISTINCT v.id_uo) = 1) x
   ON (d.id = x.id_documento)
 WHEN MATCHED THEN UPDATE SET d.id_unita_operativa = x.id_uo
WHERE d.id_unita_operativa IS NULL;

INSERT INTO migrazione_v3_scarti (id_documento, motivo, dettaglio)
SELECT u.id_documento, 'UO_DISCORDANTE',
       SUBSTR(u.totale || ' versamenti, ' || u.con_uo || ' con UO: '
              || (SELECT LISTAGG(e.id_uo, ',' ON OVERFLOW TRUNCATE) WITHIN GROUP (ORDER BY e.id_uo)
                    FROM (SELECT DISTINCT w.id_uo FROM versamenti w
                           WHERE w.id_documento = u.id_documento AND w.id_uo IS NOT NULL) e), 1, 255)
  FROM (SELECT v.id_documento, COUNT(*) AS totale, COUNT(v.id_uo) AS con_uo, COUNT(DISTINCT v.id_uo) AS distinte
          FROM versamenti v
          JOIN documenti d ON d.id = v.id_documento
         WHERE d.id_unita_operativa IS NULL
         GROUP BY v.id_documento) u
 WHERE u.distinte > 1
    OR (u.con_uo > 0 AND u.con_uo < u.totale);

MERGE INTO documenti d
USING (SELECT v.id_documento, TRUNC(MAX(v.data_pubblicazione)) AS data_pubblicazione
         FROM versamenti v
        WHERE v.id_documento IN (SELECT g.id_documento FROM gp_mig_gruppi g)
        GROUP BY v.id_documento
       HAVING MAX(v.data_pubblicazione) IS NOT NULL) x
   ON (d.id = x.id_documento)
 WHEN MATCHED THEN UPDATE SET d.data_pubblicazione = x.data_pubblicazione
WHERE d.data_pubblicazione IS NULL;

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
       v.data_ora_ultimo_aggiornamento = SYSTIMESTAMP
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
       op.data_ultimo_aggiornamento = SYSTIMESTAMP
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
   ON (d.id = x.id_documento)
 WHEN MATCHED THEN UPDATE SET d.data_ultimo_aggiornamento = x.massima
WHERE x.massima > d.data_ultimo_aggiornamento;

-- 9. Debitori senza opzioni di pagamento: non dovrebbero esistere, se compaiono
-- derivano da dati scritti fuori dalla migrazione e vanno completati a mano.
INSERT INTO migrazione_v3_scarti (id_documento, motivo, dettaglio)
SELECT pd.id_documento, 'DEBITORE_SENZA_OPZIONI', d.identificativo
  FROM pd_debitori pd
  JOIN debitori d ON d.id = pd.id_debitore
 WHERE pd.data_rimozione IS NULL
   AND NOT EXISTS (SELECT 1 FROM opzioni_pagamento op WHERE op.id_pd_debitore = pd.id);

COMMIT;

-- Riepilogo dei casi da controllare, per motivo. Il dettaglio e' in
-- migrazione_v3_scarti.
SELECT 'migrazione_v3_scarti: ' || COUNT(*) || ' casi ' || motivo AS riepilogo
  FROM migrazione_v3_scarti
 GROUP BY motivo
 ORDER BY motivo;
