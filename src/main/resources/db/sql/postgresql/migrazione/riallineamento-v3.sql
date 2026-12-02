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
-- Va eseguito con psql -v ON_ERROR_STOP=1, per fermarsi al primo errore.

-- R1. Versamenti aggiunti da v2 a un debitore gia' migrato di una posizione. Si
-- collegano all'unica opzione di quel debitore: una rata numerica a un
-- PIANO_RATEALE, se quel numero non c'e' ancora, con numero_rata = cod_rata; un
-- versamento senza rata a una SOLUZIONE_UNICA, in coda alle pendenze che ha gia'.
-- Gli altri casi non hanno un'opzione certa: restano senza e la sezione di
-- migrazione li segnala come NON_COLLEGABILE. Un versamento di un debitore nuovo
-- per la posizione lo migra la sezione di migrazione, con un debitore nuovo.
DROP TABLE IF EXISTS gp_mig_aggancio;

CREATE TABLE gp_mig_aggancio AS
SELECT v.id AS id_versamento, o.id AS id_opzione,
       CASE WHEN v.cod_rata ~ '^[1-9][0-9]*$' THEN CAST(v.cod_rata AS INT) END AS numero_rata
  FROM versamenti v
  JOIN pd_debitori pd ON pd.id_documento = v.id_documento AND pd.data_rimozione IS NULL
  JOIN debitori db ON db.id = pd.id_debitore AND UPPER(db.identificativo) = UPPER(v.debitore_identificativo)
  JOIN opzioni_pagamento o ON o.id_pd_debitore = pd.id
 WHERE v.id_opzione_pagamento IS NULL
   AND o.tipologia = 'PIANO_RATEALE'
   AND v.cod_rata ~ '^[1-9][0-9]*$'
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

UPDATE versamenti v
   SET id_opzione_pagamento = g.id_opzione,
       numero_rata = g.numero_rata
  FROM gp_mig_aggancio g
 WHERE v.id = g.id_versamento;

DROP TABLE gp_mig_aggancio;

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
       data_ultimo_aggiornamento = now()
 WHERE stato <> 'ANNULLATA'
   AND EXISTS (SELECT 1 FROM versamenti v WHERE v.id_opzione_pagamento = opzioni_pagamento.id)
   AND NOT EXISTS (SELECT 1 FROM versamenti v
                    WHERE v.id_opzione_pagamento = opzioni_pagamento.id
                      AND v.stato_versamento <> 'ANNULLATO');

UPDATE opzioni_pagamento
   SET stato = 'ATTIVATA',
       versione = versione + 1,
       data_ultimo_aggiornamento = now()
 WHERE stato = 'DISPONIBILE'
   AND EXISTS (SELECT 1 FROM versamenti v
                WHERE v.id_opzione_pagamento = opzioni_pagamento.id
                  AND v.stato_versamento NOT IN ('NON_ESEGUITO', 'ANNULLATO'));


-- ===========================================================================
-- Migrazione dei dati al modello v3
-- ===========================================================================
-- Porta i dati v2 nel modello delle posizioni debitorie di
-- govpay-common-pendenze, con le regole dei suoi script
-- migrazione/05_documenti_orfani.sql e 06_opzioni_pagamento_documenti_esistenti.sql:
-- i versamenti di un documento si raggruppano per debitore, e ogni debitore ha
-- una riga in debitori, una in pd_debitori e le proprie opzioni di pagamento.
-- Gira a ogni aggiornamento ed e' rieseguibile: ogni passo considera solo i
-- versamenti senza opzione di pagamento. I casi che non si possono migrare, o che
-- vanno controllati, finiscono in migrazione_v3_scarti, svuotata a ogni
-- esecuzione: dopo averli corretti si riesegue la patch. In fondo un riepilogo
-- riporta il numero di casi per motivo.

-- Casi dell'ultima esecuzione. Non e' in gov_pay.sql: si elimina a bonifica
-- conclusa, con DROP TABLE migrazione_v3_scarti.
CREATE TABLE IF NOT EXISTS migrazione_v3_scarti
(
	id_documento BIGINT,
	id_versamento BIGINT,
	motivo VARCHAR(35) NOT NULL,
	dettaglio VARCHAR(255),
	data TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

DELETE FROM migrazione_v3_scarti;

-- Decodifica della causale v2 nel formato '01 ' || base64(UTF-8), che
-- Versamento.CausaleSemplice scrive. Restituisce NULL se il testo non e' un
-- base64 valido o non e' UTF-8: la conversione altrimenti interromperebbe la
-- patch. La funzione e' in pg_temp e sparisce a fine sessione.
CREATE OR REPLACE FUNCTION pg_temp.gp_decodifica_causale(causale TEXT) RETURNS TEXT AS $$
BEGIN
    IF substring(causale FROM 1 FOR 3) <> '01 ' THEN
        RETURN NULL;
    END IF;
    RETURN NULLIF(convert_from(decode(substring(causale FROM 4), 'base64'), 'UTF8'), '');
EXCEPTION
    WHEN OTHERS THEN
        RETURN NULL;
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- 1. Versamenti senza documento. In v3 ogni pendenza appartiene a una posizione
-- debitoria: per ciascuno si crea un documento 'MIGR-' || id del versamento, con
-- la causale come descrizione e la UO e le date del versamento. Se la causale
-- manca o non si decodifica (i formati '02' e '03' non sono piu' prodotti da
-- nessun percorso di scrittura) la descrizione e' il codice della pendenza; una
-- causale presente ma non decodificabile si segnala. Si scartano i versamenti il
-- cui codice e' gia' usato da un documento della stessa applicazione e dello
-- stesso dominio.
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
       COALESCE(pg_temp.gp_decodifica_causale(v.causale_versamento), v.cod_versamento_ente),
       v.id_dominio,
       v.id_applicazione,
       v.id_uo,
       v.data_creazione,
       v.data_ora_ultimo_aggiornamento
  FROM versamenti v
 WHERE v.id_documento IS NULL
   AND NOT EXISTS (SELECT 1 FROM migrazione_v3_scarti s WHERE s.id_versamento = v.id);

UPDATE versamenti v
   SET id_documento = d.id
  FROM documenti d
 WHERE v.id_documento IS NULL
   AND d.cod_documento = 'MIGR-' || v.id
   AND d.id_applicazione = v.id_applicazione
   AND d.id_dominio = v.id_dominio
   AND NOT EXISTS (SELECT 1 FROM migrazione_v3_scarti s WHERE s.id_versamento = v.id);

INSERT INTO migrazione_v3_scarti (id_documento, id_versamento, motivo, dettaglio)
SELECT v.id_documento, v.id, 'CAUSALE_NON_DECODIFICABILE', substring(v.causale_versamento FROM 1 FOR 255)
  FROM versamenti v
  JOIN documenti d ON d.id = v.id_documento
 WHERE d.cod_documento = 'MIGR-' || v.id
   AND v.causale_versamento IS NOT NULL
   AND pg_temp.gp_decodifica_causale(v.causale_versamento) IS NULL;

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
-- documento, dopo i debitori gia' migrati. Gli id di debitori, pd_debitori e
-- opzioni_pagamento si assegnano qui, dalle sequence.
DROP TABLE IF EXISTS pg_temp.gp_gruppi;
CREATE TEMPORARY TABLE gp_gruppi AS
WITH versamenti_candidati AS (
    SELECT v.id, v.id_documento, UPPER(v.debitore_identificativo) AS chiave, v.cod_rata, v.stato_versamento
      FROM versamenti v
     WHERE v.id_documento IS NOT NULL
       AND v.id_opzione_pagamento IS NULL
       AND COALESCE(TRIM(v.debitore_identificativo), '') <> ''
),
classificazione AS (
    SELECT id_documento, chiave,
           MIN(id) AS primo_versamento,
           COUNT(*) AS totale,
           COUNT(*) FILTER (WHERE cod_rata IS NULL) AS n_null,
           COUNT(*) FILTER (WHERE cod_rata ~ '^[1-9][0-9]*$') AS n_numerico,
           COUNT(DISTINCT CASE WHEN cod_rata ~ '^[1-9][0-9]*$' THEN cod_rata::int END) AS n_numerico_distinti,
           COUNT(*) FILTER (WHERE cod_rata ~ '^(ENTRO[0-9]+|OLTRE[0-9]+|RIDOTTO|SCONTATO)$') AS n_soglia,
           COUNT(DISTINCT CASE WHEN cod_rata ~ '^(ENTRO[0-9]+|OLTRE[0-9]+|RIDOTTO|SCONTATO)$' THEN cod_rata END) AS n_soglia_distinti,
           COUNT(*) FILTER (WHERE stato_versamento = 'ANNULLATO') AS n_annullato,
           COUNT(*) FILTER (WHERE stato_versamento NOT IN ('NON_ESEGUITO', 'ANNULLATO')) AS n_altro,
           string_agg(COALESCE(cod_rata, 'NULL'), ',' ORDER BY id) AS cod_rate
      FROM versamenti_candidati
     GROUP BY id_documento, chiave
)
SELECT c.id_documento, c.chiave, c.primo_versamento, c.cod_rate,
       CASE WHEN c.n_null = c.totale THEN 'SOLUZIONE_UNICA'
            WHEN c.n_numerico = c.totale AND c.n_numerico_distinti = c.totale THEN 'PIANO_RATEALE'
            WHEN c.n_soglia = c.totale AND c.n_soglia_distinti = c.totale THEN 'SOGLIE'
       END AS tipologia,
       CASE WHEN c.n_annullato = c.totale THEN 'ANNULLATA'
            WHEN c.n_altro > 0 THEN 'ATTIVATA'
            ELSE 'DISPONIBILE'
       END AS stato,
       EXISTS (SELECT 1 FROM pd_debitori pd JOIN debitori d ON d.id = pd.id_debitore
                WHERE pd.id_documento = c.id_documento AND UPPER(d.identificativo) = c.chiave) AS gia_migrato,
       CAST(NULL AS INT) AS posizione,
       CAST(NULL AS BIGINT) AS id_debitore,
       CAST(NULL AS BIGINT) AS id_pd_debitore,
       CAST(NULL AS BIGINT) AS id_opzione
  FROM classificazione c;

INSERT INTO migrazione_v3_scarti (id_documento, id_versamento, motivo, dettaglio)
SELECT g.id_documento, g.primo_versamento, 'COD_RATA_ANOMALO',
       substring(g.chiave || ': ' || g.cod_rate FROM 1 FOR 255)
  FROM gp_gruppi g
 WHERE g.tipologia IS NULL;

-- Versamenti aggiunti da v2 a un debitore gia' migrato: la migrazione non li
-- collega, perche' non e' certo a quale opzione del debitore appartengano.
-- Lo fa, quando e' chiaro, il passo R1 di migrazione/riallineamento-v3.sql;
-- gli altri si segnalano.
INSERT INTO migrazione_v3_scarti (id_documento, id_versamento, motivo, dettaglio)
SELECT g.id_documento, g.primo_versamento, 'NON_COLLEGABILE',
       substring(g.chiave || ': ' || g.cod_rate FROM 1 FOR 255)
  FROM gp_gruppi g
 WHERE g.tipologia IS NOT NULL AND g.gia_migrato;

DELETE FROM gp_gruppi WHERE tipologia IS NULL OR gia_migrato;

UPDATE gp_gruppi g
   SET posizione = x.posizione,
       id_debitore = nextval('seq_debitori'),
       id_pd_debitore = nextval('seq_pd_debitori'),
       id_opzione = CASE WHEN g.tipologia <> 'SOGLIE' THEN nextval('seq_opzioni_pagamento') END
  FROM (SELECT g2.id_documento, g2.chiave,
               COALESCE((SELECT MAX(pd.posizione) + 1 FROM pd_debitori pd WHERE pd.id_documento = g2.id_documento), 0)
               + DENSE_RANK() OVER (PARTITION BY g2.id_documento ORDER BY g2.primo_versamento) - 1 AS posizione
          FROM gp_gruppi g2) x
 WHERE x.id_documento = g.id_documento AND x.chiave = g.chiave;

-- 4. Debitori, dai campi debitore_* del primo versamento del gruppo. Telefono e
-- fax non hanno una colonna di destinazione e restano su versamenti.
-- debitore_tipo e' facoltativo in v2 ma obbligatorio in v3: se manca, G per una
-- partita IVA (11 cifre), F altrimenti.
INSERT INTO debitori (id, tipo, identificativo, anagrafica, indirizzo, civico, cap, localita,
        provincia, nazione, email, cellulare)
SELECT g.id_debitore,
       COALESCE(v.debitore_tipo, CASE WHEN v.debitore_identificativo ~ '^[0-9]{11}$' THEN 'G' ELSE 'F' END),
       v.debitore_identificativo, v.debitore_anagrafica, v.debitore_indirizzo, v.debitore_civico,
       v.debitore_cap, v.debitore_localita, v.debitore_provincia, v.debitore_nazione,
       v.debitore_email, v.debitore_cellulare
  FROM gp_gruppi g
  JOIN versamenti v ON v.id = g.primo_versamento;

INSERT INTO pd_debitori (id, id_documento, id_debitore, posizione)
SELECT g.id_pd_debitore, g.id_documento, g.id_debitore, g.posizione
  FROM gp_gruppi g;

-- 5. Opzioni A e B: una per gruppo, con tutti i suoi versamenti. numero_rata e'
-- cod_rata per il piano rateale; per la soluzione unica 1..n in ordine di id.
-- gen_random_uuid() richiede PostgreSQL 13 o successivo.
INSERT INTO opzioni_pagamento (id, id_opzione_pagamento, id_pd_debitore, tipologia, stato, versione,
        data_creazione, data_ultimo_aggiornamento)
SELECT g.id_opzione, gen_random_uuid(), g.id_pd_debitore, g.tipologia, g.stato, 0, now(), now()
  FROM gp_gruppi g
 WHERE g.tipologia <> 'SOGLIE';

UPDATE versamenti v
   SET id_opzione_pagamento = n.id_opzione,
       numero_rata = n.numero_rata
  FROM (SELECT c.id, g.id_opzione,
               CASE WHEN g.tipologia = 'PIANO_RATEALE' THEN c.cod_rata::int
                    ELSE ROW_NUMBER() OVER (PARTITION BY c.id_documento, UPPER(c.debitore_identificativo) ORDER BY c.id)
               END AS numero_rata
          FROM versamenti c
          JOIN gp_gruppi g ON g.id_documento = c.id_documento AND g.chiave = UPPER(c.debitore_identificativo)
         WHERE c.id_opzione_pagamento IS NULL
           AND g.tipologia <> 'SOGLIE') n
 WHERE v.id = n.id;

-- 6. Opzioni C: una per versamento, SOLUZIONE_UNICA_ENTRO/_OLTRE con i giorni dal
-- codice, SOLUZIONE_UNICA_RIDOTTO/_SCONTATO senza giorni; numero_rata 1. Lo stato
-- viene dal suo versamento.
WITH versamenti_soglia AS (
    SELECT c.id, g.id_pd_debitore,
           CASE WHEN c.cod_rata LIKE 'ENTRO%' THEN 'SOLUZIONE_UNICA_ENTRO'
                WHEN c.cod_rata LIKE 'OLTRE%' THEN 'SOLUZIONE_UNICA_OLTRE'
                WHEN c.cod_rata = 'SCONTATO' THEN 'SOLUZIONE_UNICA_SCONTATO'
                ELSE 'SOLUZIONE_UNICA_RIDOTTO'
           END AS tipologia,
           CASE WHEN c.cod_rata ~ '^(ENTRO|OLTRE)[0-9]+$'
                THEN substring(c.cod_rata FROM '[0-9]+$')::int
           END AS giorni,
           CASE WHEN c.stato_versamento = 'NON_ESEGUITO' THEN 'DISPONIBILE'
                WHEN c.stato_versamento = 'ANNULLATO' THEN 'ANNULLATA'
                ELSE 'ATTIVATA'
           END AS stato,
           nextval('seq_opzioni_pagamento') AS id_opzione
      FROM versamenti c
      JOIN gp_gruppi g ON g.id_documento = c.id_documento AND g.chiave = UPPER(c.debitore_identificativo)
     WHERE c.id_opzione_pagamento IS NULL
       AND g.tipologia = 'SOGLIE'
),
nuove_opzioni AS (
    INSERT INTO opzioni_pagamento (id, id_opzione_pagamento, id_pd_debitore, tipologia, giorni, stato,
            versione, data_creazione, data_ultimo_aggiornamento)
    SELECT id_opzione, gen_random_uuid(), id_pd_debitore, tipologia, giorni, stato, 0, now(), now()
      FROM versamenti_soglia
    RETURNING id
)
-- Il join con nuove_opzioni serve: un CTE che modifica dati viene eseguito solo
-- se la query finale lo referenzia.
UPDATE versamenti v
   SET id_opzione_pagamento = vs.id_opzione,
       numero_rata = 1
  FROM versamenti_soglia vs
  JOIN nuove_opzioni no ON no.id = vs.id_opzione
 WHERE v.id = vs.id;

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
   SET data_creazione = x.data_creazione,
       data_ultimo_aggiornamento = x.data_ultimo_aggiornamento
  FROM (SELECT v.id_documento,
               MIN(v.data_creazione) AS data_creazione,
               MAX(v.data_ora_ultimo_aggiornamento) AS data_ultimo_aggiornamento
          FROM versamenti v
         WHERE v.id_documento IS NOT NULL
         GROUP BY v.id_documento) x
 WHERE d.id = x.id_documento
   AND d.data_creazione = TIMESTAMP '1970-01-01 00:00:00';

UPDATE documenti d
   SET id_unita_operativa = x.id_uo
  FROM (SELECT v.id_documento, MAX(v.id_uo) AS id_uo
          FROM versamenti v
         WHERE v.id_documento IS NOT NULL
         GROUP BY v.id_documento
        HAVING COUNT(v.id_uo) = COUNT(*) AND COUNT(DISTINCT v.id_uo) = 1) x
 WHERE d.id = x.id_documento
   AND d.id_unita_operativa IS NULL;

INSERT INTO migrazione_v3_scarti (id_documento, motivo, dettaglio)
SELECT v.id_documento, 'UO_DISCORDANTE',
       substring(COUNT(*) || ' versamenti, ' || COUNT(v.id_uo) || ' con UO: '
                 || string_agg(DISTINCT v.id_uo::text, ',') FROM 1 FOR 255)
  FROM versamenti v
  JOIN documenti d ON d.id = v.id_documento
 WHERE d.id_unita_operativa IS NULL
 GROUP BY v.id_documento
HAVING COUNT(DISTINCT v.id_uo) > 1
    OR (COUNT(v.id_uo) > 0 AND COUNT(v.id_uo) < COUNT(*));

UPDATE documenti d
   SET data_pubblicazione = x.data_pubblicazione
  FROM (SELECT v.id_documento, CAST(MAX(v.data_pubblicazione) AS DATE) AS data_pubblicazione
          FROM versamenti v
         WHERE v.id_documento IN (SELECT g.id_documento FROM gp_gruppi g)
         GROUP BY v.id_documento
        HAVING MAX(v.data_pubblicazione) IS NOT NULL) x
 WHERE d.id = x.id_documento
   AND d.data_pubblicazione IS NULL;

DROP TABLE gp_gruppi;

-- 8. Mutua esclusione sull'intera posizione: le opzioni DISPONIBILI di una
-- posizione che ne ha una ATTIVATA, di qualunque suo debitore, non sono piu'
-- praticabili e diventano ANNULLATA, insieme ai loro versamenti, come fa
-- PosizioneDebitoriaService.attiva() della libreria. Vale su tutta la tabella, non
-- solo sulle righe appena migrate. Due opzioni ATTIVATA nella stessa posizione si
-- lasciano come sono.
WITH opzioni_annullate AS (
    UPDATE opzioni_pagamento op
       SET stato = 'ANNULLATA',
           data_ultimo_aggiornamento = now()
      FROM pd_debitori pd
     WHERE pd.id = op.id_pd_debitore
       AND op.stato = 'DISPONIBILE'
       AND EXISTS (SELECT 1 FROM opzioni_pagamento altra
                     JOIN pd_debitori pd_altra ON pd_altra.id = altra.id_pd_debitore
                    WHERE pd_altra.id_documento = pd.id_documento
                      AND altra.stato = 'ATTIVATA')
    RETURNING op.id
)
UPDATE versamenti v
   SET stato_versamento = 'ANNULLATO',
       data_ora_ultimo_aggiornamento = now()
  FROM opzioni_annullate oa
 WHERE v.id_opzione_pagamento = oa.id
   AND v.stato_versamento = 'NON_ESEGUITO';

-- Data di ultimo aggiornamento delle posizioni, solo in avanti: la piu' recente
-- tra quella del documento e quelle dei suoi versamenti. L'annullamento qui sopra
-- modifica i versamenti, e il core v2, fino al passaggio a v3, li aggiorna senza
-- toccare il documento.
UPDATE documenti d
   SET data_ultimo_aggiornamento = x.massima
  FROM (SELECT v.id_documento, MAX(v.data_ora_ultimo_aggiornamento) AS massima
          FROM versamenti v
         WHERE v.id_documento IS NOT NULL
         GROUP BY v.id_documento) x
 WHERE d.id = x.id_documento
   AND x.massima > d.data_ultimo_aggiornamento;

-- 9. Debitori senza opzioni di pagamento: non dovrebbero esistere, se compaiono
-- derivano da dati scritti fuori dalla migrazione e vanno completati a mano.
INSERT INTO migrazione_v3_scarti (id_documento, motivo, dettaglio)
SELECT pd.id_documento, 'DEBITORE_SENZA_OPZIONI', d.identificativo
  FROM pd_debitori pd
  JOIN debitori d ON d.id = pd.id_debitore
 WHERE pd.data_rimozione IS NULL
   AND NOT EXISTS (SELECT 1 FROM opzioni_pagamento op WHERE op.id_pd_debitore = pd.id);

DROP FUNCTION IF EXISTS pg_temp.gp_decodifica_causale(TEXT);

-- Riepilogo dei casi da controllare, per motivo. Il dettaglio e' in
-- migrazione_v3_scarti.
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN SELECT motivo, COUNT(*) AS n FROM migrazione_v3_scarti GROUP BY motivo ORDER BY motivo LOOP
        RAISE NOTICE 'migrazione_v3_scarti: % casi %', r.n, r.motivo;
    END LOOP;
END $$;
