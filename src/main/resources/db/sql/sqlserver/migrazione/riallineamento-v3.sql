-- Riallineamento al modello v3 (Issue #901)
--
-- Da eseguire una volta, al passaggio all'API v3, su un database gia' aggiornato
-- alla 3.11.0. Tra l'aggiornamento e il passaggio il core v2 ha continuato a
-- scrivere: ha creato versamenti nuovi, ne ha aggiunti a posizioni gia' migrate e
-- ha aggiornato lo stato di quelli migrati, senza toccare le opzioni di pagamento.
-- Lo script:
--  R1. collega i versamenti aggiunti a un debitore gia' migrato all'unica
--      opzione di quel debitore, quando e' chiaro come: una rata nuova di un
--      PIANO_RATEALE, o un versamento senza rata di una SOLUZIONE_UNICA; gli
--      altri restano negli scarti;
--  R2. porta lo stato delle opzioni migrate allo stato attuale dei versamenti,
--      solo in avanti: DISPONIBILE diventa ATTIVATA se un versamento risulta
--      pagato, e un'opzione diventa ANNULLATA se tutti i suoi versamenti lo sono;
-- poi ripete la migrazione della patch 3.11.0 per le righe ancora da migrare.
--
-- La sezione "Migrazione dei dati al modello v3" e' la stessa di
-- patch/3.11.0.sql: si modifica li' e si ricopia qui, e
-- src/main/resources/db/check-riallineamento-v3.sh verifica che coincidano.
-- Come la patch e' rieseguibile.
-- Va eseguito con sqlcmd -b, per fermarsi al primo errore.

-- R1. Versamenti aggiunti da v2 a un debitore gia' migrato di una posizione. Si
-- collegano all'unica opzione di quel debitore: una rata numerica a un
-- PIANO_RATEALE, se quel numero non c'e' ancora, con numero_rata = cod_rata; un
-- versamento senza rata a una SOLUZIONE_UNICA, in coda alle pendenze che ha gia'.
-- Gli altri casi non hanno un'opzione certa: restano senza e la sezione di
-- migrazione li segnala come NON_COLLEGABILE. Un versamento di un debitore nuovo
-- per la posizione lo migra la sezione di migrazione, con un debitore nuovo.
IF OBJECT_ID('gp_mig_aggancio', 'U') IS NOT NULL DROP TABLE gp_mig_aggancio;
GO

SELECT v.id AS id_versamento, o.id AS id_opzione,
       CASE WHEN v.cod_rata COLLATE Latin1_General_BIN NOT LIKE '%[^0-9]%' AND v.cod_rata COLLATE Latin1_General_BIN LIKE '[1-9]%' THEN CAST(v.cod_rata AS INT) END AS numero_rata
  INTO gp_mig_aggancio
  FROM versamenti v
  JOIN pd_debitori pd ON pd.id_documento = v.id_documento AND pd.data_rimozione IS NULL
  JOIN debitori db ON db.id = pd.id_debitore AND UPPER(db.identificativo) = UPPER(v.debitore_identificativo)
  JOIN opzioni_pagamento o ON o.id_pd_debitore = pd.id
 WHERE v.id_opzione_pagamento IS NULL
   AND o.tipologia = 'PIANO_RATEALE'
   AND v.cod_rata COLLATE Latin1_General_BIN NOT LIKE '%[^0-9]%' AND v.cod_rata COLLATE Latin1_General_BIN LIKE '[1-9]%'
   AND (SELECT COUNT(*) FROM opzioni_pagamento a WHERE a.id_pd_debitore = pd.id) = 1
   AND NOT EXISTS (SELECT 1 FROM versamenti w
                    WHERE w.id_opzione_pagamento = o.id AND CAST(w.numero_rata AS VARCHAR(20)) = v.cod_rata)
   AND (SELECT COUNT(*) FROM versamenti n
         WHERE n.id_documento = v.id_documento AND n.id_opzione_pagamento IS NULL
           AND UPPER(n.debitore_identificativo) = UPPER(v.debitore_identificativo)
           AND n.cod_rata = v.cod_rata) = 1
UNION ALL
SELECT v.id, o.id,
       (SELECT MAX(w.numero_rata) FROM versamenti w WHERE w.id_opzione_pagamento = o.id)
       + (SELECT COUNT(*) FROM versamenti n
           WHERE n.id_documento = v.id_documento AND n.id_opzione_pagamento IS NULL
             AND UPPER(n.debitore_identificativo) = UPPER(v.debitore_identificativo)
             AND n.cod_rata IS NULL AND n.id <= v.id)
  FROM versamenti v
  JOIN pd_debitori pd ON pd.id_documento = v.id_documento AND pd.data_rimozione IS NULL
  JOIN debitori db ON db.id = pd.id_debitore AND UPPER(db.identificativo) = UPPER(v.debitore_identificativo)
  JOIN opzioni_pagamento o ON o.id_pd_debitore = pd.id
 WHERE v.id_opzione_pagamento IS NULL
   AND o.tipologia = 'SOLUZIONE_UNICA'
   AND v.cod_rata IS NULL
   AND (SELECT COUNT(*) FROM opzioni_pagamento a WHERE a.id_pd_debitore = pd.id) = 1;
GO

UPDATE v
   SET v.id_opzione_pagamento = g.id_opzione,
       v.numero_rata = g.numero_rata
  FROM versamenti v
  JOIN gp_mig_aggancio g ON g.id_versamento = v.id;
GO

DROP TABLE gp_mig_aggancio;
GO

-- R2. Stato delle opzioni, solo in avanti. v2 aggiorna lo stato dei versamenti
-- ma non quello delle opzioni: un'opzione DISPONIBILE con un versamento pagato
-- diventa ATTIVATA, e un'opzione con tutti i versamenti ANNULLATO diventa
-- ANNULLATA. Uno stato non torna mai indietro: un'opzione ATTIVATA resta tale
-- anche se i suoi versamenti risultano ancora da pagare. Le alternative
-- DISPONIBILI di un'opzione ATTIVATA le annulla il passo 8 della migrazione.
-- versione cresce come a ogni modifica fatta dalla libreria.
UPDATE opzioni_pagamento
   SET stato = 'ANNULLATA',
       versione = versione + 1,
       data_ultimo_aggiornamento = SYSDATETIME()
 WHERE stato <> 'ANNULLATA'
   AND EXISTS (SELECT 1 FROM versamenti v WHERE v.id_opzione_pagamento = opzioni_pagamento.id)
   AND NOT EXISTS (SELECT 1 FROM versamenti v
                    WHERE v.id_opzione_pagamento = opzioni_pagamento.id
                      AND v.stato_versamento <> 'ANNULLATO');

UPDATE opzioni_pagamento
   SET stato = 'ATTIVATA',
       versione = versione + 1,
       data_ultimo_aggiornamento = SYSDATETIME()
 WHERE stato = 'DISPONIBILE'
   AND EXISTS (SELECT 1 FROM versamenti v
                WHERE v.id_opzione_pagamento = opzioni_pagamento.id
                  AND v.stato_versamento NOT IN ('NON_ESEGUITO', 'ANNULLATO'));
GO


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
-- si assegnano qui, a partire dal massimo esistente, con IDENTITY_INSERT, per
-- collegare le righe tra loro senza rileggerle.
-- SQL Server non ha espressioni regolari: i formati si controllano con LIKE e la
-- collation binaria, che come le regex degli altri dialetti distingue maiuscole e
-- minuscole. Richiede SQL Server 2017 o successivo (STRING_AGG).
-- I metodi del tipo XML, usati per decodificare la causale, vogliono
-- QUOTED_IDENTIFIER ON, che sqlcmd non imposta da solo.
SET QUOTED_IDENTIFIER ON;
GO

-- Casi dell'ultima esecuzione. Non e' in gov_pay.sql: si elimina a bonifica
-- conclusa, con DROP TABLE migrazione_v3_scarti.
IF OBJECT_ID('migrazione_v3_scarti', 'U') IS NULL
CREATE TABLE migrazione_v3_scarti
(
	id_documento BIGINT,
	id_versamento BIGINT,
	motivo VARCHAR(35) NOT NULL,
	dettaglio VARCHAR(255),
	data DATETIME2 NOT NULL DEFAULT CURRENT_TIMESTAMP
);
GO

DELETE FROM migrazione_v3_scarti;

IF OBJECT_ID('gp_mig_causali', 'U') IS NOT NULL DROP TABLE gp_mig_causali;
IF OBJECT_ID('gp_mig_gruppi', 'U') IS NOT NULL DROP TABLE gp_mig_gruppi;
IF OBJECT_ID('gp_mig_soglie', 'U') IS NOT NULL DROP TABLE gp_mig_soglie;
GO

-- 1. Versamenti senza documento. In v3 ogni pendenza appartiene a una posizione
-- debitoria: per ciascuno si crea un documento 'MIGR-' || id del versamento, con
-- la causale come descrizione e la UO e le date del versamento. La causale v2 e'
-- '01 ' || base64(UTF-8), come la scrive Versamento.CausaleSemplice. Il base64 si
-- controlla prima, perche' la sua decodifica di un testo non valido
-- interromperebbe la patch. I byte decodificati passano da un documento XML che
-- dichiara la codifica UTF-8: convertirli direttamente in VARCHAR li leggerebbe
-- nella code page del database, e le lettere accentate risulterebbero alterate.
-- TRY_CONVERT restituisce NULL se i byte non sono UTF-8 valido.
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
GO

INSERT INTO gp_mig_causali (id, descrizione)
SELECT v.id,
       CAST(TRY_CONVERT(XML,
           CONVERT(VARBINARY(MAX), '<?xml version="1.0" encoding="UTF-8"?><x><![CDATA[')
           + CAST(N'' AS XML).value('xs:base64Binary(sql:column("b.b64"))', 'VARBINARY(MAX)')
           + CONVERT(VARBINARY(MAX), ']]></x>')
       ).value('(/x)[1]', 'NVARCHAR(1024)') AS VARCHAR(1024))
  FROM versamenti v
 CROSS APPLY (SELECT SUBSTRING(v.causale_versamento, 4, 8000) AS b64) b
 WHERE (v.id_documento IS NULL
        OR EXISTS (SELECT 1 FROM documenti d
                    WHERE d.id = v.id_documento AND d.cod_documento = 'MIGR-' + CAST(v.id AS VARCHAR(20))))
   AND SUBSTRING(v.causale_versamento, 1, 3) = '01 '
   AND LEN(b.b64) > 0
   AND LEN(b.b64) % 4 = 0
   AND b.b64 COLLATE Latin1_General_BIN NOT LIKE '%[^A-Za-z0-9+/=]%'
   AND SUBSTRING(b.b64, 1, LEN(b.b64) - 2) NOT LIKE '%=%';

INSERT INTO migrazione_v3_scarti (id_versamento, motivo, dettaglio)
SELECT v.id, 'COLLISIONE_COD_DOCUMENTO', 'MIGR-' + CAST(v.id AS VARCHAR(20))
  FROM versamenti v
 WHERE v.id_documento IS NULL
   AND EXISTS (SELECT 1 FROM documenti d
                WHERE d.cod_documento = 'MIGR-' + CAST(v.id AS VARCHAR(20))
                  AND d.id_applicazione = v.id_applicazione
                  AND d.id_dominio = v.id_dominio);

INSERT INTO documenti (cod_documento, descrizione, id_dominio, id_applicazione, id_unita_operativa,
        data_creazione, data_ultimo_aggiornamento)
SELECT 'MIGR-' + CAST(v.id AS VARCHAR(20)),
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

UPDATE v
   SET v.id_documento = d.id
  FROM versamenti v
  JOIN documenti d
    ON d.cod_documento = 'MIGR-' + CAST(v.id AS VARCHAR(20))
   AND d.id_applicazione = v.id_applicazione
   AND d.id_dominio = v.id_dominio
 WHERE v.id_documento IS NULL
   AND NOT EXISTS (SELECT 1 FROM migrazione_v3_scarti s WHERE s.id_versamento = v.id);

INSERT INTO migrazione_v3_scarti (id_documento, id_versamento, motivo, dettaglio)
SELECT v.id_documento, v.id, 'CAUSALE_NON_DECODIFICABILE', SUBSTRING(v.causale_versamento, 1, 255)
  FROM versamenti v
  JOIN documenti d ON d.id = v.id_documento
  LEFT JOIN gp_mig_causali c ON c.id = v.id
 WHERE d.cod_documento = 'MIGR-' + CAST(v.id AS VARCHAR(20))
   AND v.causale_versamento IS NOT NULL
   AND NULLIF(c.descrizione, '') IS NULL;
GO

-- 2. Versamenti senza identificativo del debitore: non si puo' creare il
-- debitore, restano fuori dalla migrazione.
INSERT INTO migrazione_v3_scarti (id_documento, id_versamento, motivo)
SELECT v.id_documento, v.id, 'DEBITORE_ASSENTE'
  FROM versamenti v
 WHERE v.id_documento IS NOT NULL
   AND v.id_opzione_pagamento IS NULL
   AND COALESCE(LTRIM(RTRIM(v.debitore_identificativo)), '') = '';
GO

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
SELECT c.id_documento, c.chiave, c.primo_versamento, c.cod_rate,
       CASE WHEN c.n_null = c.totale THEN 'SOLUZIONE_UNICA'
            WHEN c.n_numerico = c.totale AND c.n_numerico_distinti = c.totale THEN 'PIANO_RATEALE'
            WHEN c.n_soglia = c.totale AND c.n_soglia_distinti = c.totale THEN 'SOGLIE'
       END AS tipologia,
       CAST(CASE WHEN c.n_annullato = c.totale THEN 'ANNULLATA'
                 WHEN c.n_altro > 0 THEN 'ATTIVATA'
                 ELSE 'DISPONIBILE'
            END AS VARCHAR(35)) AS stato,
       CASE WHEN EXISTS (SELECT 1 FROM pd_debitori pd JOIN debitori d ON d.id = pd.id_debitore
                          WHERE pd.id_documento = c.id_documento AND UPPER(d.identificativo) = c.chiave)
            THEN 1 ELSE 0 END AS gia_migrato,
       CAST(NULL AS INT) AS posizione,
       CAST(NULL AS BIGINT) AS id_debitore,
       CAST(NULL AS BIGINT) AS id_pd_debitore,
       CAST(NULL AS BIGINT) AS id_opzione
  INTO gp_mig_gruppi
  FROM (SELECT x.id_documento, x.chiave,
               MIN(x.id) AS primo_versamento,
               COUNT(*) AS totale,
               SUM(CASE WHEN x.cod_rata IS NULL THEN 1 ELSE 0 END) AS n_null,
               SUM(x.numerico) AS n_numerico,
               COUNT(DISTINCT CASE WHEN x.numerico = 1 THEN CAST(x.cod_rata AS BIGINT) END) AS n_numerico_distinti,
               SUM(x.soglia) AS n_soglia,
               COUNT(DISTINCT CASE WHEN x.soglia = 1 THEN x.cod_rata END) AS n_soglia_distinti,
               SUM(CASE WHEN x.stato_versamento = 'ANNULLATO' THEN 1 ELSE 0 END) AS n_annullato,
               SUM(CASE WHEN x.stato_versamento NOT IN ('NON_ESEGUITO', 'ANNULLATO') THEN 1 ELSE 0 END) AS n_altro,
               SUBSTRING(STRING_AGG(CAST(COALESCE(x.cod_rata, 'NULL') AS VARCHAR(MAX)), ',') WITHIN GROUP (ORDER BY x.id), 1, 200) AS cod_rate
          FROM (SELECT v.id, v.id_documento, UPPER(v.debitore_identificativo) AS chiave, v.cod_rata, v.stato_versamento,
                       CASE WHEN v.cod_rata COLLATE Latin1_General_BIN NOT LIKE '%[^0-9]%'
                                 AND v.cod_rata COLLATE Latin1_General_BIN LIKE '[1-9]%' THEN 1 ELSE 0 END AS numerico,
                       CASE WHEN v.cod_rata COLLATE Latin1_General_BIN IN ('RIDOTTO', 'SCONTATO')
                                 OR ((v.cod_rata COLLATE Latin1_General_BIN LIKE 'ENTRO[0-9]%'
                                      OR v.cod_rata COLLATE Latin1_General_BIN LIKE 'OLTRE[0-9]%')
                                     AND SUBSTRING(v.cod_rata, 6, 30) NOT LIKE '%[^0-9]%') THEN 1 ELSE 0 END AS soglia
                  FROM versamenti v
                 WHERE v.id_documento IS NOT NULL
                   AND v.id_opzione_pagamento IS NULL
                   AND COALESCE(LTRIM(RTRIM(v.debitore_identificativo)), '') <> '') x
         GROUP BY x.id_documento, x.chiave) c;
GO

INSERT INTO migrazione_v3_scarti (id_documento, id_versamento, motivo, dettaglio)
SELECT g.id_documento, g.primo_versamento, 'COD_RATA_ANOMALO', SUBSTRING(g.chiave + ': ' + g.cod_rate, 1, 255)
  FROM gp_mig_gruppi g
 WHERE g.tipologia IS NULL;

-- Versamenti aggiunti da v2 a un debitore gia' migrato: la migrazione non li
-- collega, perche' non e' certo a quale opzione del debitore appartengano.
-- Lo fa, quando e' chiaro, il passo R1 di migrazione/riallineamento-v3.sql;
-- gli altri si segnalano.
INSERT INTO migrazione_v3_scarti (id_documento, id_versamento, motivo, dettaglio)
SELECT g.id_documento, g.primo_versamento, 'NON_COLLEGABILE', SUBSTRING(g.chiave + ': ' + g.cod_rate, 1, 255)
  FROM gp_mig_gruppi g
 WHERE g.tipologia IS NOT NULL AND g.gia_migrato = 1;

DELETE FROM gp_mig_gruppi WHERE tipologia IS NULL OR gia_migrato = 1;

UPDATE g
   SET g.posizione = COALESCE((SELECT MAX(pd.posizione) + 1 FROM pd_debitori pd WHERE pd.id_documento = g.id_documento), 0)
                     + x.ordine,
       g.id_debitore = (SELECT COALESCE(MAX(id), 0) FROM debitori) + x.n,
       g.id_pd_debitore = (SELECT COALESCE(MAX(id), 0) FROM pd_debitori) + x.n,
       g.id_opzione = CASE WHEN g.tipologia <> 'SOGLIE'
                           THEN (SELECT COALESCE(MAX(id), 0) FROM opzioni_pagamento) + x.n_opzione END
  FROM gp_mig_gruppi g
  JOIN (SELECT id_documento, chiave,
               ROW_NUMBER() OVER (ORDER BY id_documento, primo_versamento) AS n,
               ROW_NUMBER() OVER (PARTITION BY id_documento ORDER BY primo_versamento) - 1 AS ordine,
               SUM(CASE WHEN tipologia <> 'SOGLIE' THEN 1 ELSE 0 END)
                   OVER (ORDER BY id_documento, primo_versamento ROWS UNBOUNDED PRECEDING) AS n_opzione
          FROM gp_mig_gruppi) x
    ON x.id_documento = g.id_documento AND x.chiave = g.chiave;
GO

-- 4. Debitori, dai campi debitore_* del primo versamento del gruppo. Telefono e
-- fax non hanno una colonna di destinazione e restano su versamenti.
-- debitore_tipo e' facoltativo in v2 ma obbligatorio in v3: se manca, G per una
-- partita IVA (11 cifre), F altrimenti.
SET IDENTITY_INSERT debitori ON;
INSERT INTO debitori (id, tipo, identificativo, anagrafica, indirizzo, civico, cap, localita,
        provincia, nazione, email, cellulare)
SELECT g.id_debitore,
       COALESCE(v.debitore_tipo,
           CASE WHEN LEN(v.debitore_identificativo) = 11
                 AND v.debitore_identificativo NOT LIKE '%[^0-9]%' THEN 'G' ELSE 'F' END),
       v.debitore_identificativo, v.debitore_anagrafica, v.debitore_indirizzo, v.debitore_civico,
       v.debitore_cap, v.debitore_localita, v.debitore_provincia, v.debitore_nazione,
       v.debitore_email, v.debitore_cellulare
  FROM gp_mig_gruppi g
  JOIN versamenti v ON v.id = g.primo_versamento;
SET IDENTITY_INSERT debitori OFF;

SET IDENTITY_INSERT pd_debitori ON;
INSERT INTO pd_debitori (id, id_documento, id_debitore, posizione)
SELECT g.id_pd_debitore, g.id_documento, g.id_debitore, g.posizione
  FROM gp_mig_gruppi g;
SET IDENTITY_INSERT pd_debitori OFF;
GO

-- 5. Opzioni A e B: una per gruppo, con tutti i suoi versamenti. numero_rata e'
-- cod_rata per il piano rateale; per la soluzione unica 1..n in ordine di id.
SET IDENTITY_INSERT opzioni_pagamento ON;
INSERT INTO opzioni_pagamento (id, id_opzione_pagamento, id_pd_debitore, tipologia, stato, versione,
        data_creazione, data_ultimo_aggiornamento)
SELECT g.id_opzione, NEWID(), g.id_pd_debitore, g.tipologia, g.stato, 0, SYSDATETIME(), SYSDATETIME()
  FROM gp_mig_gruppi g
 WHERE g.tipologia <> 'SOGLIE';
SET IDENTITY_INSERT opzioni_pagamento OFF;

UPDATE v
   SET v.id_opzione_pagamento = n.id_opzione,
       v.numero_rata = n.numero_rata
  FROM versamenti v
  JOIN (SELECT c.id, g.id_opzione,
               CASE WHEN g.tipologia = 'PIANO_RATEALE' THEN CAST(c.cod_rata AS INT)
                    ELSE ROW_NUMBER() OVER (PARTITION BY c.id_documento, UPPER(c.debitore_identificativo) ORDER BY c.id)
               END AS numero_rata
          FROM versamenti c
          JOIN gp_mig_gruppi g ON g.id_documento = c.id_documento AND g.chiave = UPPER(c.debitore_identificativo)
         WHERE c.id_opzione_pagamento IS NULL
           AND g.tipologia <> 'SOGLIE') n ON n.id = v.id;
GO

-- 6. Opzioni C: una per versamento, SOLUZIONE_UNICA_ENTRO/_OLTRE con i giorni dal
-- codice, SOLUZIONE_UNICA_RIDOTTO/_SCONTATO senza giorni; numero_rata 1. Lo stato
-- viene dal suo versamento.
SELECT c.id AS id_versamento, g.id_pd_debitore,
       CAST(CASE WHEN c.cod_rata LIKE 'ENTRO%' THEN 'SOLUZIONE_UNICA_ENTRO'
                 WHEN c.cod_rata LIKE 'OLTRE%' THEN 'SOLUZIONE_UNICA_OLTRE'
                 WHEN c.cod_rata = 'SCONTATO' THEN 'SOLUZIONE_UNICA_SCONTATO'
                 ELSE 'SOLUZIONE_UNICA_RIDOTTO'
            END AS VARCHAR(35)) AS tipologia,
       CASE WHEN c.cod_rata LIKE 'ENTRO%' OR c.cod_rata LIKE 'OLTRE%'
            THEN CAST(SUBSTRING(c.cod_rata, 6, 30) AS INT)
       END AS giorni,
       CAST(CASE WHEN c.stato_versamento = 'NON_ESEGUITO' THEN 'DISPONIBILE'
                 WHEN c.stato_versamento = 'ANNULLATO' THEN 'ANNULLATA'
                 ELSE 'ATTIVATA'
            END AS VARCHAR(35)) AS stato,
       (SELECT COALESCE(MAX(id), 0) FROM opzioni_pagamento) + ROW_NUMBER() OVER (ORDER BY c.id) AS id_opzione
  INTO gp_mig_soglie
  FROM versamenti c
  JOIN gp_mig_gruppi g ON g.id_documento = c.id_documento AND g.chiave = UPPER(c.debitore_identificativo)
 WHERE c.id_opzione_pagamento IS NULL
   AND g.tipologia = 'SOGLIE';
GO

SET IDENTITY_INSERT opzioni_pagamento ON;
INSERT INTO opzioni_pagamento (id, id_opzione_pagamento, id_pd_debitore, tipologia, giorni, stato, versione,
        data_creazione, data_ultimo_aggiornamento)
SELECT s.id_opzione, NEWID(), s.id_pd_debitore, s.tipologia, s.giorni, s.stato, 0, SYSDATETIME(), SYSDATETIME()
  FROM gp_mig_soglie s;
SET IDENTITY_INSERT opzioni_pagamento OFF;

UPDATE v
   SET v.id_opzione_pagamento = s.id_opzione,
       v.numero_rata = 1
  FROM versamenti v
  JOIN gp_mig_soglie s ON s.id_versamento = v.id;
GO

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
UPDATE d
   SET d.data_creazione = x.data_creazione,
       d.data_ultimo_aggiornamento = x.data_ultimo_aggiornamento
  FROM documenti d
  JOIN (SELECT v.id_documento,
               MIN(v.data_creazione) AS data_creazione,
               MAX(v.data_ora_ultimo_aggiornamento) AS data_ultimo_aggiornamento
          FROM versamenti v
         WHERE v.id_documento IS NOT NULL
         GROUP BY v.id_documento) x ON x.id_documento = d.id
 WHERE d.data_creazione = '1970-01-01T00:00:00';

UPDATE d
   SET d.id_unita_operativa = x.id_uo
  FROM documenti d
  JOIN (SELECT v.id_documento, MAX(v.id_uo) AS id_uo
          FROM versamenti v
         WHERE v.id_documento IS NOT NULL
         GROUP BY v.id_documento
        HAVING COUNT(v.id_uo) = COUNT(*) AND COUNT(DISTINCT v.id_uo) = 1) x ON x.id_documento = d.id
 WHERE d.id_unita_operativa IS NULL;

INSERT INTO migrazione_v3_scarti (id_documento, motivo, dettaglio)
SELECT u.id_documento, 'UO_DISCORDANTE',
       SUBSTRING(CAST(u.totale AS VARCHAR(20)) + ' versamenti, ' + CAST(u.con_uo AS VARCHAR(20)) + ' con UO: '
                 + COALESCE(u.elenco, ''), 1, 255)
  FROM (SELECT v.id_documento, COUNT(*) AS totale, COUNT(v.id_uo) AS con_uo, COUNT(DISTINCT v.id_uo) AS distinte,
               (SELECT STRING_AGG(CAST(e.id_uo AS VARCHAR(MAX)), ',') WITHIN GROUP (ORDER BY e.id_uo)
                  FROM (SELECT DISTINCT w.id_uo FROM versamenti w
                         WHERE w.id_documento = v.id_documento AND w.id_uo IS NOT NULL) e) AS elenco
          FROM versamenti v
          JOIN documenti d ON d.id = v.id_documento
         WHERE d.id_unita_operativa IS NULL
         GROUP BY v.id_documento) u
 WHERE u.distinte > 1
    OR (u.con_uo > 0 AND u.con_uo < u.totale);

UPDATE d
   SET d.data_pubblicazione = x.data_pubblicazione
  FROM documenti d
  JOIN (SELECT v.id_documento, CAST(MAX(v.data_pubblicazione) AS DATE) AS data_pubblicazione
          FROM versamenti v
         WHERE v.id_documento IN (SELECT g.id_documento FROM gp_mig_gruppi g)
         GROUP BY v.id_documento
        HAVING MAX(v.data_pubblicazione) IS NOT NULL) x ON x.id_documento = d.id
 WHERE d.data_pubblicazione IS NULL;
GO

-- 8. Mutua esclusione sull'intera posizione: le opzioni DISPONIBILI di una
-- posizione che ne ha una ATTIVATA, di qualunque suo debitore, non sono piu'
-- praticabili e diventano ANNULLATA, insieme ai loro versamenti, come fa
-- PosizioneDebitoriaService.attiva() della libreria. Vale su tutta la tabella, non
-- solo sulle righe appena migrate. Due opzioni ATTIVATA nella stessa posizione si
-- lasciano come sono. Prima i versamenti: dopo, le opzioni da annullare non
-- sarebbero piu' riconoscibili.
UPDATE versamenti
   SET stato_versamento = 'ANNULLATO',
       data_ora_ultimo_aggiornamento = SYSDATETIME()
 WHERE stato_versamento = 'NON_ESEGUITO'
   AND id_opzione_pagamento IN (
       SELECT op.id FROM opzioni_pagamento op
         JOIN pd_debitori pd ON pd.id = op.id_pd_debitore
        WHERE op.stato = 'DISPONIBILE'
          AND EXISTS (SELECT 1 FROM opzioni_pagamento altra
                        JOIN pd_debitori pd_altra ON pd_altra.id = altra.id_pd_debitore
                       WHERE pd_altra.id_documento = pd.id_documento
                         AND altra.stato = 'ATTIVATA'));

UPDATE op
   SET op.stato = 'ANNULLATA',
       op.data_ultimo_aggiornamento = SYSDATETIME()
  FROM opzioni_pagamento op
  JOIN pd_debitori pd ON pd.id = op.id_pd_debitore
 WHERE op.stato = 'DISPONIBILE'
   AND EXISTS (SELECT 1 FROM opzioni_pagamento altra
                 JOIN pd_debitori pd_altra ON pd_altra.id = altra.id_pd_debitore
                WHERE pd_altra.id_documento = pd.id_documento
                  AND altra.stato = 'ATTIVATA');

-- Data di ultimo aggiornamento delle posizioni, solo in avanti: la piu' recente
-- tra quella del documento e quelle dei suoi versamenti. L'annullamento qui sopra
-- modifica i versamenti, e il core v2, fino al passaggio a v3, li aggiorna senza
-- toccare il documento.
UPDATE d
   SET d.data_ultimo_aggiornamento = x.massima
  FROM documenti d
  JOIN (SELECT v.id_documento, MAX(v.data_ora_ultimo_aggiornamento) AS massima
          FROM versamenti v
         WHERE v.id_documento IS NOT NULL
         GROUP BY v.id_documento) x ON x.id_documento = d.id
 WHERE x.massima > d.data_ultimo_aggiornamento;

-- 9. Debitori senza opzioni di pagamento: non dovrebbero esistere, se compaiono
-- derivano da dati scritti fuori dalla migrazione e vanno completati a mano.
INSERT INTO migrazione_v3_scarti (id_documento, motivo, dettaglio)
SELECT pd.id_documento, 'DEBITORE_SENZA_OPZIONI', d.identificativo
  FROM pd_debitori pd
  JOIN debitori d ON d.id = pd.id_debitore
 WHERE pd.data_rimozione IS NULL
   AND NOT EXISTS (SELECT 1 FROM opzioni_pagamento op WHERE op.id_pd_debitore = pd.id);
GO

DROP TABLE gp_mig_causali;
DROP TABLE gp_mig_gruppi;
DROP TABLE gp_mig_soglie;
GO

-- Riepilogo dei casi da controllare, per motivo. Il dettaglio e' in
-- migrazione_v3_scarti.
DECLARE @gp_riepilogo NVARCHAR(200);
DECLARE gp_cur_riepilogo CURSOR LOCAL FOR
    SELECT N'migrazione_v3_scarti: ' + CAST(COUNT(*) AS NVARCHAR(20)) + N' casi ' + motivo
      FROM migrazione_v3_scarti
     GROUP BY motivo
     ORDER BY motivo;
OPEN gp_cur_riepilogo;
FETCH NEXT FROM gp_cur_riepilogo INTO @gp_riepilogo;
WHILE @@FETCH_STATUS = 0
BEGIN
    PRINT @gp_riepilogo;
    FETCH NEXT FROM gp_cur_riepilogo INTO @gp_riepilogo;
END;
CLOSE gp_cur_riepilogo;
DEALLOCATE gp_cur_riepilogo;
GO
