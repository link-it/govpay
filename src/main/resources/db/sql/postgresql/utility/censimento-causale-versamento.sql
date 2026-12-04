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

-- 1. Set di caratteri del database
SELECT pg_encoding_to_char(encoding) AS set_di_caratteri FROM pg_database WHERE datname = current_database();

-- 2. Righe per formato
SELECT formato, COUNT(*) AS righe, MAX(CHAR_LENGTH(causale_versamento)) AS lunghezza_massima
  FROM (SELECT causale_versamento,
               CASE WHEN causale_versamento IS NULL THEN 'NULL'
                    WHEN causale_versamento = '' THEN 'VUOTA'
                    WHEN SUBSTR(causale_versamento, 1, 3) IN ('01 ', '02 ', '03 ') THEN SUBSTR(causale_versamento, 1, 2)
                    ELSE 'IN_CHIARO' END AS formato
          FROM versamenti) x
 GROUP BY formato
 ORDER BY formato;

-- 3. Formato 01. I byte del testo sono quelli del base64 meno il riempimento; un testo
-- non e' rappresentabile se il database non e' UTF8 e contiene byte oltre 0x7F.
SELECT COUNT(*) AS righe_01,
       SUM(CASE WHEN valida THEN 0 ELSE 1 END) AS base64_non_valido,
       MAX(CASE WHEN valida THEN CHAR_LENGTH(b64) / 4 * 3 - (CHAR_LENGTH(b64) - CHAR_LENGTH(REPLACE(b64, '=', ''))) END) AS max_byte_testo,
       SUM(CASE WHEN valida AND pg_encoding_to_char((SELECT encoding FROM pg_database WHERE datname = current_database())) <> 'UTF8'
                 AND encode(decode(b64, 'base64'), 'hex') ~ '^(..)*[89a-f]' THEN 1 ELSE 0 END) AS non_rappresentabili
  FROM (SELECT SUBSTR(causale_versamento, 4) AS b64,
               SUBSTR(causale_versamento, 4) ~ '^[A-Za-z0-9+/]+={0,2}$' AND CHAR_LENGTH(SUBSTR(causale_versamento, 4)) % 4 = 0 AS valida
          FROM versamenti
         WHERE SUBSTR(causale_versamento, 1, 3) = '01 ') x;
