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
-- La colonna e' VARCHAR: il testo decodificato perde i caratteri che la code page
-- della sua collation non ha. QUOTED_IDENTIFIER serve ai metodi XML della decodifica.

SET QUOTED_IDENTIFIER ON;
GO

-- 1. Collation e code page della colonna
SELECT c.collation_name AS collation, COLLATIONPROPERTY(c.collation_name, 'CodePage') AS code_page
  FROM sys.columns c
 WHERE c.object_id = OBJECT_ID('versamenti') AND c.name = 'causale_versamento';
GO

-- 2. Righe per formato
SELECT formato, COUNT(*) AS righe, MAX(LEN(causale_versamento)) AS lunghezza_massima
  FROM (SELECT causale_versamento,
               CASE WHEN causale_versamento IS NULL THEN 'NULL'
                    WHEN causale_versamento = '' THEN 'VUOTA'
                    WHEN SUBSTRING(causale_versamento, 1, 3) IN ('01 ', '02 ', '03 ') THEN SUBSTRING(causale_versamento, 1, 2)
                    ELSE 'IN_CHIARO' END AS formato
          FROM versamenti) x
 GROUP BY formato
 ORDER BY formato;
GO

-- 3. Formato 01. SQL Server non ha espressioni regolari: il base64 e' valido se
-- contiene solo l'alfabeto base64, '=' solo in fondo, e ha lunghezza multipla di 4.
-- I byte passano da un documento XML che dichiara UTF-8 (come nella patch 3.11.0);
-- un testo non e' rappresentabile se, convertito in VARCHAR, non torna uguale.
SELECT COUNT(*) AS righe_01,
       SUM(CASE WHEN valida = 1 THEN 0 ELSE 1 END) AS base64_non_valido,
       MAX(CASE WHEN valida = 1 THEN DATALENGTH(b64) / 4 * 3 - (DATALENGTH(b64) - DATALENGTH(REPLACE(b64, '=', ''))) END) AS max_byte_testo,
       SUM(CASE WHEN valida = 1
                 AND (testo IS NULL OR CAST(CAST(testo AS VARCHAR(1024)) AS NVARCHAR(1024)) <> testo COLLATE Latin1_General_BIN)
                THEN 1 ELSE 0 END) AS non_rappresentabili
  FROM (SELECT b.b64, v.valida,
               CASE WHEN v.valida = 1 THEN
                 TRY_CONVERT(XML,
                     CONVERT(VARBINARY(MAX), '<?xml version="1.0" encoding="UTF-8"?><x><![CDATA[')
                     + CAST(N'' AS XML).value('xs:base64Binary(sql:column("b.b64"))', 'VARBINARY(MAX)')
                     + CONVERT(VARBINARY(MAX), ']]></x>')
                 ).value('(/x)[1]', 'NVARCHAR(1024)') END AS testo
          FROM versamenti
         CROSS APPLY (SELECT SUBSTRING(causale_versamento, 4, 8000) AS b64) b
         CROSS APPLY (SELECT CASE WHEN DATALENGTH(b.b64) > 0 AND DATALENGTH(b.b64) % 4 = 0
                                   AND b.b64 COLLATE Latin1_General_BIN NOT LIKE '%[^A-Za-z0-9+/=]%'
                                   AND b.b64 COLLATE Latin1_General_BIN NOT LIKE '%=[^=]%'
                                  THEN 1 ELSE 0 END AS valida) v
         WHERE SUBSTRING(causale_versamento, 1, 3) = '01 ') x;
GO
