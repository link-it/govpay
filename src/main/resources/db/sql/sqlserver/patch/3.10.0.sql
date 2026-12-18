-- 3.10.0

-- Rimozione connettore FTP dall'intermediario: eliminazione dei connettori
-- FTP censiti nella tabella connettori e drop della colonna cod_connettore_ftp
-- dalla tabella intermediari.
-- La DELETE va eseguita solo se la colonna c'e' ancora: riapplicando la patch a
-- un'installazione gia' alla 3.10 la colonna e' stata eliminata poco sotto, e la
-- sottoquery fallirebbe. Lo statement e' dinamico perche' altrimenti il
-- riferimento alla colonna assente sarebbe un errore di compilazione, che la
-- guardia non eviterebbe.
IF COL_LENGTH('intermediari', 'cod_connettore_ftp') IS NOT NULL
    EXEC('DELETE FROM connettori WHERE cod_connettore IN (SELECT cod_connettore_ftp FROM intermediari WHERE cod_connettore_ftp IS NOT NULL)');
GO

-- SQL Server non supporta IF EXISTS su ALTER TABLE ... DROP COLUMN prima di 2016:
-- guard con COL_LENGTH per idempotenza.
IF COL_LENGTH('intermediari', 'cod_connettore_ftp') IS NOT NULL
    ALTER TABLE intermediari DROP COLUMN cod_connettore_ftp;
GO

-- Tracciamento dell'IP del richiedente sull'audit trail.
IF COL_LENGTH('gp_audit', 'ip_richiedente') IS NULL
    ALTER TABLE gp_audit ADD ip_richiedente VARCHAR(45);
GO

-- Integrazione a SEND: attualizzazione dell'importo della pendenza
-- con le spese di notifica sostenute tramite SEND.
IF COL_LENGTH('versamenti', 'send_abilitato') IS NULL
    ALTER TABLE versamenti ADD send_abilitato BIT NOT NULL DEFAULT 0;
IF COL_LENGTH('versamenti', 'send_importo_totale') IS NULL
    ALTER TABLE versamenti ADD send_importo_totale DECIMAL(15,2);
IF COL_LENGTH('versamenti', 'send_data_aggiornamento') IS NULL
    ALTER TABLE versamenti ADD send_data_aggiornamento DATETIME2;
-- NAV notificato su SEND, da usare per l'attualizzazione al posto del numero avviso
-- della pendenza quando l'avviso notificato e' stato sostituito (Issue #912).
IF COL_LENGTH('versamenti', 'send_nav') IS NULL
    ALTER TABLE versamenti ADD send_nav VARCHAR(18);

IF COL_LENGTH('domini', 'cod_connettore_send') IS NULL
    ALTER TABLE domini ADD cod_connettore_send VARCHAR(255);
GO

-- Indici a supporto della cursor pagination delle console-api su GET /pendenze
-- e GET /ricevute: sort fisso (data DESC, id DESC) della query keyset. Senza
-- questi indici la paginazione degrada a scan sequenziale su tabelle grandi.
-- Dichiarati qui e non in govpay-console-api: impattano tabelle del core,
-- quindi per la regola di proprieta' delle patch stanno nel core e nel govpay.xsd.
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
     WHERE name = 'idx_versamenti_data_ult_agg_id'
       AND object_id = OBJECT_ID('dbo.versamenti')
)
    CREATE INDEX idx_versamenti_data_ult_agg_id
        ON versamenti (data_ora_ultimo_aggiornamento DESC, id DESC);
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
     WHERE name = 'idx_rpt_data_msg_ricevuta_id'
       AND object_id = OBJECT_ID('dbo.rpt')
)
    CREATE INDEX idx_rpt_data_msg_ricevuta_id
        ON rpt (data_msg_ricevuta DESC, id DESC);
GO

-- Issue #881 del cruscotto (govpay-console-api#80): preferenze d'uso dell'operatore,
-- JSON opaco che interpreta il solo frontend. Dichiarata qui e non in
-- govpay-console-api perche' operatori e' una tabella del core.
-- Il tipo e' quello che il generatore usa per un xsd:string senza facet, che
-- cambia da dialetto a dialetto: TEXT non esiste su oracle e sqlserver.
IF COL_LENGTH('operatori', 'preferenze') IS NULL
    ALTER TABLE operatori ADD preferenze VARCHAR(max);
GO

-- govpay-gde-api#43: un evento del Giornale degli Eventi puo' riferirsi alla
-- posizione debitoria complessiva, identificata da cod_documento insieme a
-- cod_applicazione, oltre che alla singola pendenza (cod_versamento_ente).
-- Dichiarata qui e non in govpay-gde-api perche' eventi e' una tabella del core.
IF COL_LENGTH('eventi', 'cod_documento') IS NULL
    ALTER TABLE eventi ADD cod_documento VARCHAR(35);
GO

-- Indice per le ricerche degli eventi di una posizione debitoria (filtro
-- codDocumento di govpay-gde-api), come idx_evt_fk_vrs per la singola pendenza.
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
     WHERE name = 'idx_evt_documento'
       AND object_id = OBJECT_ID('dbo.eventi')
)
    CREATE INDEX idx_evt_documento ON eventi (cod_applicazione, cod_documento);
GO

-- Allineamento dei default dei tre booleani fra installazione nuova e aggiornata.
-- Le patch che introducono le colonne non lasciano il default che gov_pay.sql
-- dichiara: esegui_recupero_rt e notifica_inviata sono aggiunte dalla 3.9 senza
-- default, e send_abilitato e' aggiunta qui sopra con DEFAULT 0, che serve solo
-- perche' la colonna e' NOT NULL su una tabella popolata e che la baseline non ha.
-- Su questo dialetto il default e' un constraint con nome generato dal sistema:
-- per aggiungerlo serve una guardia sull'esistenza, e per toglierlo serve
-- risalire al nome, che non e' noto a priori.
IF NOT EXISTS (SELECT 1 FROM sys.default_constraints
                WHERE parent_object_id = OBJECT_ID('rendicontazioni')
                  AND parent_column_id = COLUMNPROPERTY(OBJECT_ID('rendicontazioni'), 'esegui_recupero_rt', 'ColumnId'))
    ALTER TABLE rendicontazioni ADD DEFAULT 'true' FOR esegui_recupero_rt;
GO

IF NOT EXISTS (SELECT 1 FROM sys.default_constraints
                WHERE parent_object_id = OBJECT_ID('rendicontazioni')
                  AND parent_column_id = COLUMNPROPERTY(OBJECT_ID('rendicontazioni'), 'notifica_inviata', 'ColumnId'))
    ALTER TABLE rendicontazioni ADD DEFAULT 'false' FOR notifica_inviata;
GO

DECLARE @nome_default SYSNAME;
SELECT @nome_default = name FROM sys.default_constraints
 WHERE parent_object_id = OBJECT_ID('versamenti')
   AND parent_column_id = COLUMNPROPERTY(OBJECT_ID('versamenti'), 'send_abilitato', 'ColumnId');
IF @nome_default IS NOT NULL
    EXEC('ALTER TABLE versamenti DROP CONSTRAINT [' + @nome_default + ']');
GO

-- La sonda update-rnd sorvegliava il batch interno di acquisizione dei flussi di
-- rendicontazione, eliminato con la procedura SOAP: nessuno la aggiorna piu', e
-- su un'installazione nuova non viene piu' creata. Senza questa DELETE
-- un'installazione aggiornata se la porterebbe dietro, ferma all'ultimo
-- aggiornamento e segnalata in errore dal cruscotto.
DELETE FROM sonde WHERE nome = 'update-rnd';

-- Data di pubblicazione della pendenza: fino a quella data l'avviso non esiste per pagoPA
-- e non viene inviato all'ACA (Issue #914). Esposta anche nella vista v_versamenti, che espone
-- anche le colonne send_* per gli elenchi delle pendenze.
IF COL_LENGTH('versamenti', 'data_pubblicazione') IS NULL
    ALTER TABLE versamenti ADD data_pubblicazione DATETIME2;
GO

IF OBJECT_ID('v_versamenti', 'V') IS NOT NULL
    DROP VIEW v_versamenti;
GO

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
GO

-- Causale dei versamenti in chiaro (#929). Fino alla 3.9 versamenti.causale_versamento
-- e' codificata: '01 ' seguito dal testo in base64 (UTF-8); i formati '02' (spezzoni)
-- e '03' (spezzoni con importo) non dovrebbero esistere. Dalla 3.10 la colonna
-- contiene il testo in chiaro. Prima della patch si puo' lanciare
-- utility/censimento-causale-versamento.sql per sapere cosa verra' convertito.
-- Si convertono solo i valori nel formato atteso: un base64 non valido, o un testo
-- che non e' UTF-8 valido, resta com'e' ed e' contato nel riepilogo. I byte
-- decodificati passano da un documento XML che dichiara UTF-8, come nella
-- migrazione al modello v3; i caratteri che la code page della colonna non ha
-- diventano il carattere piu' simile (per esempio L per Ł) o '?'. Le righe convertite non hanno piu' il prefisso, quindi la patch si
-- puo' rieseguire, anche dopo un'interruzione: riparte dalle righe ancora
-- codificate. Non cambia nessun'altra colonna: data_ora_ultimo_aggiornamento e le
-- date ACA restano come sono. Con il database in recovery FULL il log cresce
-- durante la conversione: fare un backup del log, o passare temporaneamente a SIMPLE.
-- I metodi XML richiedono QUOTED_IDENTIFIER ON, che sqlcmd non imposta da solo.
SET QUOTED_IDENTIFIER ON;
GO

-- Formato 01, a blocchi di id: ogni UPDATE e' una transazione, piccola anche su
-- tabelle grandi.
DECLARE @blocco BIGINT = 20000;
DECLARE @da BIGINT;
DECLARE @max BIGINT;
SELECT @da = MIN(id), @max = MAX(id) FROM versamenti;
WHILE @da <= @max
BEGIN
    UPDATE v
       SET causale_versamento = d.testo
      FROM versamenti v
     CROSS APPLY (SELECT SUBSTRING(v.causale_versamento, 4, 8000) AS b64) b
     CROSS APPLY (SELECT CASE WHEN LEN(b.b64) > 0 AND LEN(b.b64) % 4 = 0
                               AND b.b64 COLLATE Latin1_General_BIN NOT LIKE '%[^A-Za-z0-9+/=]%'
                               AND SUBSTRING(b.b64, 1, LEN(b.b64) - 2) NOT LIKE '%=%'
                              THEN CAST(TRY_CONVERT(XML,
                                       CONVERT(VARBINARY(MAX), '<?xml version="1.0" encoding="UTF-8"?><x><![CDATA[')
                                       + CAST(N'' AS XML).value('xs:base64Binary(sql:column("b.b64"))', 'VARBINARY(MAX)')
                                       + CONVERT(VARBINARY(MAX), ']]></x>')
                                   ).value('(/x)[1]', 'NVARCHAR(1024)') AS VARCHAR(1024))
                         END AS testo) d
     WHERE v.id BETWEEN @da AND @da + @blocco - 1
       AND SUBSTRING(v.causale_versamento, 1, 3) = '01 '
       AND d.testo IS NOT NULL;
    SET @da = @da + @blocco;
END;
GO

-- Formati 02 e 03: gli spezzoni in base64 sono separati da uno spazio. Si uniscono
-- con '; ' come faceva Versamento.toString(); nel formato 03 ogni spezzone e'
-- seguito dal suo importo e diventa 'importo: spezzone'. Una riga con uno spezzone
-- non decodificabile, o nel formato 03 con un numero dispari di elementi, resta
-- com'e'.
DECLARE @id BIGINT = -1;
DECLARE @causale VARCHAR(1024);
DECLARE @resto VARCHAR(1024);
DECLARE @testo NVARCHAR(4000);
DECLARE @valida BIT;
DECLARE @pezzi TABLE (pos INT IDENTITY(1, 1), pezzo VARCHAR(1024), testo NVARCHAR(1024));
WHILE 1 = 1
BEGIN
    SELECT TOP 1 @id = id, @causale = causale_versamento FROM versamenti
     WHERE id > @id AND SUBSTRING(causale_versamento, 1, 3) IN ('02 ', '03 ')
     ORDER BY id;
    IF @@ROWCOUNT = 0 BREAK;
    DELETE FROM @pezzi;
    SET @resto = SUBSTRING(@causale, 4, 1024) + ' ';
    WHILE CHARINDEX(' ', @resto) > 0
    BEGIN
        INSERT INTO @pezzi (pezzo) VALUES (SUBSTRING(@resto, 1, CHARINDEX(' ', @resto) - 1));
        SET @resto = SUBSTRING(@resto, CHARINDEX(' ', @resto) + 1, 1024);
    END;
    UPDATE p
       SET testo = CASE WHEN LEN(p.pezzo) > 0 AND LEN(p.pezzo) % 4 = 0
                         AND p.pezzo COLLATE Latin1_General_BIN NOT LIKE '%[^A-Za-z0-9+/=]%'
                         AND SUBSTRING(p.pezzo, 1, LEN(p.pezzo) - 2) NOT LIKE '%=%'
                        THEN TRY_CONVERT(XML,
                                 CONVERT(VARBINARY(MAX), '<?xml version="1.0" encoding="UTF-8"?><x><![CDATA[')
                                 + CAST(N'' AS XML).value('xs:base64Binary(sql:column("p.pezzo"))', 'VARBINARY(MAX)')
                                 + CONVERT(VARBINARY(MAX), ']]></x>')
                             ).value('(/x)[1]', 'NVARCHAR(1024)')
                   END
      FROM @pezzi p;
    SET @valida = CASE WHEN EXISTS (SELECT 1 FROM @pezzi WHERE testo IS NULL) THEN 0
                       WHEN SUBSTRING(@causale, 1, 2) = '03' AND (SELECT COUNT(*) FROM @pezzi) % 2 <> 0 THEN 0
                       ELSE 1 END;
    IF @valida = 1
    BEGIN
        IF SUBSTRING(@causale, 1, 2) = '02'
            SELECT @testo = STRING_AGG(CAST(testo AS NVARCHAR(MAX)), N'; ') WITHIN GROUP (ORDER BY pos)
              FROM @pezzi;
        ELSE
            SELECT @testo = STRING_AGG(CAST(i.testo + N': ' + s.testo AS NVARCHAR(MAX)), N'; ') WITHIN GROUP (ORDER BY s.pos)
              FROM @pezzi s JOIN @pezzi i ON i.pos = s.pos + 1
             WHERE s.pos % 2 = 1;
        UPDATE versamenti SET causale_versamento = CAST(SUBSTRING(@testo, 1, 1024) AS VARCHAR(1024)) WHERE id = @id;
    END;
END;
GO

-- Riepilogo: righe ancora con un prefisso di codifica, da controllare con
-- utility/censimento-causale-versamento.sql.
DECLARE @riepilogo VARCHAR(200);
DECLARE riepilogo CURSOR LOCAL FAST_FORWARD FOR
    SELECT 'causale_versamento: ' + CAST(COUNT(*) AS VARCHAR(20)) + ' righe ancora nel formato ' + SUBSTRING(causale_versamento, 1, 2)
      FROM versamenti
     WHERE SUBSTRING(causale_versamento, 1, 3) IN ('01 ', '02 ', '03 ')
     GROUP BY SUBSTRING(causale_versamento, 1, 2)
     ORDER BY SUBSTRING(causale_versamento, 1, 2);
OPEN riepilogo;
FETCH NEXT FROM riepilogo INTO @riepilogo;
WHILE @@FETCH_STATUS = 0
BEGIN
    PRINT @riepilogo;
    FETCH NEXT FROM riepilogo INTO @riepilogo;
END;
CLOSE riepilogo;
DEALLOCATE riepilogo;
GO
