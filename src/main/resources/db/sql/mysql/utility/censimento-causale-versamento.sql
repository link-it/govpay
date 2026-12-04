-- Censimento della causale dei versamenti (link-it/govpay#929, fase 1).
--
-- Script di sola lettura, da eseguire prima della patch 3.10.0 che salva la causale
-- in chiaro. Oggi versamenti.causale_versamento contiene '01 ' seguito dal testo in
-- base64 (UTF-8); i formati '02' e '03' (spezzoni) non dovrebbero esistere.
--
-- Risultati:
--   1. set di caratteri della colonna, cioe' quali caratteri potra' contenere il
--      testo in chiaro;
--   2. righe per formato (01, 02, 03, NULL, VUOTA, IN_CHIARO) con la lunghezza
--      massima del valore salvato;
--   3. formato 01: base64 non valido, numero massimo di byte del testo decodificato
--      (deve stare in 1024), testi con caratteri che la colonna non puo' rappresentare.
--
-- Vale per MySQL e MariaDB. Le tabelle sono in latin1: il testo decodificato perde i
-- caratteri che latin1 non ha.

-- 1. Set di caratteri della colonna
SELECT character_set_name AS set_di_caratteri, collation_name AS collation
  FROM information_schema.columns
 WHERE table_schema = DATABASE() AND table_name = 'versamenti' AND column_name = 'causale_versamento';

-- 2. Righe per formato
SELECT formato, COUNT(*) AS righe, MAX(CHAR_LENGTH(causale_versamento)) AS lunghezza_massima
  FROM (SELECT causale_versamento,
               CASE WHEN causale_versamento IS NULL THEN 'NULL'
                    WHEN causale_versamento = '' THEN 'VUOTA'
                    WHEN SUBSTRING(causale_versamento, 1, 3) IN ('01 ', '02 ', '03 ') THEN SUBSTRING(causale_versamento, 1, 2)
                    ELSE 'IN_CHIARO' END AS formato
          FROM versamenti) x
 GROUP BY formato
 ORDER BY formato;

-- 3. Formato 01. I byte del testo sono quelli del base64 meno il riempimento. Un testo
-- non e' rappresentabile se, convertito in latin1, non torna uguale.
SELECT COUNT(*) AS righe_01,
       SUM(CASE WHEN valida THEN 0 ELSE 1 END) AS base64_non_valido,
       MAX(CASE WHEN valida THEN LENGTH(b64) DIV 4 * 3 - (LENGTH(b64) - LENGTH(REPLACE(b64, '=', ''))) END) AS max_byte_testo,
       SUM(CASE WHEN valida
                 AND CONVERT(CONVERT(CONVERT(FROM_BASE64(b64) USING utf8mb4) USING latin1) USING utf8mb4) COLLATE utf8mb4_bin
                     <> CONVERT(FROM_BASE64(b64) USING utf8mb4) COLLATE utf8mb4_bin
                THEN 1 ELSE 0 END) AS non_rappresentabili
  FROM (SELECT SUBSTRING(causale_versamento, 4) AS b64,
               SUBSTRING(causale_versamento, 4) REGEXP '^[A-Za-z0-9+/]+={0,2}$'
                 AND MOD(LENGTH(SUBSTRING(causale_versamento, 4)), 4) = 0 AS valida
          FROM versamenti
         WHERE SUBSTRING(causale_versamento, 1, 3) = '01 ') x;
