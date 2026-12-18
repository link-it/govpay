-- Censimento della causale dei versamenti (link-it/govpay#929, fase 1).
--
-- Script di sola lettura, da eseguire prima della patch 3.10.0 che salva la causale
-- in chiaro. Oggi versamenti.causale_versamento contiene '01 ' seguito dal testo in
-- base64 (UTF-8); i formati '02' e '03' (spezzoni) non dovrebbero esistere.
--
-- Risultati:
--   1. set di caratteri della colonna, cioe' quali caratteri potra' contenere il
--      testo in chiaro;
--   2. righe per formato (01, 02, 03, NULL, IN_CHIARO) con la lunghezza
--      massima del valore salvato;
--   3. formato 01: base64 non valido, numero massimo di byte del testo decodificato
--      (deve stare in 1024), testi con caratteri che la colonna non puo' rappresentare.
--
-- Su Oracle la stringa vuota e' NULL. Le istruzioni COLUMN servono solo a SQL*Plus.

COLUMN formato FORMAT A10

-- 1. Set di caratteri del database
SELECT value AS set_di_caratteri FROM nls_database_parameters WHERE parameter = 'NLS_CHARACTERSET';

-- 2. Righe per formato
SELECT formato, COUNT(*) AS righe, MAX(LENGTH(causale_versamento)) AS lunghezza_massima
  FROM (SELECT causale_versamento,
               CASE WHEN causale_versamento IS NULL THEN 'NULL'
                    WHEN SUBSTR(causale_versamento, 1, 3) IN ('01 ', '02 ', '03 ') THEN SUBSTR(causale_versamento, 1, 2)
                    ELSE 'IN_CHIARO' END AS formato
          FROM versamenti) x
 GROUP BY formato
 ORDER BY formato;

-- 3. Formato 01. I byte del testo sono quelli del base64 meno il riempimento. Un testo
-- non e' rappresentabile se, convertito nel set del database e riportato in UTF-8,
-- non torna uguale ai byte decodificati.
SELECT COUNT(*) AS righe_01,
       SUM(CASE WHEN valida = 1 THEN 0 ELSE 1 END) AS base64_non_valido,
       MAX(CASE WHEN valida = 1 THEN LENGTH(b64) / 4 * 3 - (LENGTH(b64) - NVL(LENGTH(REPLACE(b64, '=', '')), 0)) END) AS max_byte_testo,
       SUM(CASE WHEN valida = 1
                 AND UTL_I18N.STRING_TO_RAW(UTL_I18N.RAW_TO_CHAR(UTL_ENCODE.BASE64_DECODE(UTL_RAW.CAST_TO_RAW(b64)), 'AL32UTF8'), 'AL32UTF8')
                     <> UTL_ENCODE.BASE64_DECODE(UTL_RAW.CAST_TO_RAW(b64))
                THEN 1 ELSE 0 END) AS non_rappresentabili
  FROM (SELECT SUBSTR(causale_versamento, 4) AS b64,
               CASE WHEN REGEXP_LIKE(SUBSTR(causale_versamento, 4), '^[A-Za-z0-9+/]+={0,2}$')
                     AND MOD(LENGTH(SUBSTR(causale_versamento, 4)), 4) = 0 THEN 1 ELSE 0 END AS valida
          FROM versamenti
         WHERE SUBSTR(causale_versamento, 1, 3) = '01 ') x;
