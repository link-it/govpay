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
-- HSQL e' Unicode e non ha una funzione di decodifica base64: il punto 1 non serve e
-- nel punto 3 non si contano i testi non rappresentabili.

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

-- 3. Formato 01. I byte del testo sono quelli del base64 meno il riempimento.
SELECT COUNT(*) AS righe_01,
       SUM(CASE WHEN valida THEN 0 ELSE 1 END) AS base64_non_valido,
       MAX(CASE WHEN valida THEN CHAR_LENGTH(b64) / 4 * 3 - (CHAR_LENGTH(b64) - CHAR_LENGTH(REPLACE(b64, '=', ''))) END) AS max_byte_testo
  FROM (SELECT SUBSTRING(causale_versamento, 4) AS b64,
               CASE WHEN REGEXP_MATCHES(SUBSTRING(causale_versamento, 4), '[A-Za-z0-9+/]+={0,2}')
                     AND MOD(CHAR_LENGTH(SUBSTRING(causale_versamento, 4)), 4) = 0 THEN TRUE ELSE FALSE END AS valida
          FROM versamenti
         WHERE SUBSTRING(causale_versamento, 1, 3) = '01 ') x;
