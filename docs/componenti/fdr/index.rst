.. _componenti_fdr:

=================================
Flussi di Rendicontazione (FDR)
=================================

**govpay-fdr-batch** è il batch che acquisisce da pagoPA i Flussi di
Rendicontazione (FDR) degli Enti Creditori, li salva nel database di GovPay e
li riconcilia con i pagamenti e le pendenze.

- **Repository:** https://github.com/link-it/govpay-fdr-batch
- **README:** `README di govpay-fdr-batch <https://github.com/link-it/govpay-fdr-batch/blob/3.10.x/README.md>`__
- **Release:** https://github.com/link-it/govpay-fdr-batch/releases
- **Immagine Docker:** `linkitaly/govpay-fdr-batch <https://hub.docker.com/r/linkitaly/govpay-fdr-batch>`_
- **Versione prevista dal rilascio:** indicata dalla variabile ``BATCH_FDR_VERSION``
  del file ``.env`` dell'esempio descritto in :ref:`inst_container`.

Ruolo
-----

Il batch esegue il job Spring Batch ``fdrAcquisitionJob`` sul database di
GovPay. Per ogni dominio con l'acquisizione delle rendicontazioni abilitata
(colonna ``domini.scarica_fr``) interroga l'API ``organizations`` del servizio
FDR di pagoPA, scarica i flussi pubblicati dopo l'ultimo già acquisito, salva
la testata del flusso (tabella ``fr``) e i singoli pagamenti rendicontati
(tabella ``rendicontazioni``) e li collega ai pagamenti e alle pendenze di
GovPay, segnalando le anomalie di quadratura.

Il job è composto da questi step:

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Step
     - Cosa fa
   * - ``cleanupStep``
     - Svuota la tabella di appoggio ``fr_temp``.
   * - ``fdrFileSystemAcquisitionStep``
     - Solo con ``govpay.fdr.input.enabled=true``: acquisisce i flussi
       depositati come file JSON o XML in una directory
       (:ref:`componenti_fdr_esecuzione`).
   * - ``fdrHeadersAcquisitionStep``
     - Per ogni dominio legge l'elenco dei flussi pubblicati e salva in
       ``fr_temp`` quelli non ancora acquisiti; i domini sono elaborati in
       parallelo.
   * - ``fdrMetadataAcquisitionStep``
     - Per ogni flusso in ``fr_temp`` scarica la testata; una partizione per
       dominio.
   * - ``fdrPaymentsAcquisitionStep``
     - Scarica i pagamenti del flusso, salva ``fr`` e ``rendicontazioni``,
       esegue riconciliazione e controlli e rimuove il flusso da
       ``fr_temp``; una partizione per dominio.

Il job parte da uno scheduler interno, ogni due ore di default, una sola volta
con il profilo ``cron`` oppure a richiesta con l'API REST del batch
(:ref:`componenti_fdr_esecuzione`). Più nodi collegati allo stesso database si
coordinano tramite i metadati Spring Batch.

.. warning::

   L'API REST e gli endpoint actuator del batch non applicano autenticazione:
   vanno esposti solo sulla rete interna dei componenti GovPay.

Relazioni con GovPay e con gli altri componenti
-----------------------------------------------

.. list-table::
   :header-rows: 1
   :widths: 25 15 60

   * - Componente
     - Obbligatorio
     - Ruolo
   * - Database di GovPay
     - sì
     - Il batch legge ``domini``, ``stazioni``, ``intermediari``,
       ``connettori``, ``configurazione``, ``pagamenti``,
       ``singoli_versamenti`` e ``versamenti``; scrive ``fr`` e
       ``rendicontazioni``. Le tabelle sono create dagli script di
       installazione di GovPay: il batch non crea lo schema.
   * - Tabella ``fr_temp`` e tabelle Spring Batch
     - sì
     - Tabella di appoggio del batch e metadati delle esecuzioni, usati anche
       per evitare esecuzioni concorrenti tra nodi
       (:ref:`componenti_fdr_dispiegamento`).
   * - Servizio FDR di pagoPA
     - sì
     - API ``organizations`` da cui si scaricano elenco, testata e pagamenti
       dei flussi. URL e credenziali sono nel connettore FR
       dell'intermediario, configurato in GovPay.
   * - govpay-gde-api (:ref:`componenti_gde`)
     - no
     - Riceve un evento per ogni chiamata a pagoPA e per ogni file acquisito
       da file system, se in GovPay è abilitato il connettore del Giornale
       degli Eventi. Un GDE non raggiungibile non blocca il batch.
   * - govpay-notify-batch
     - no
     - Notifica alle applicazioni dell'Ente le rendicontazioni acquisite da
       questo batch che non hanno un pagamento in GovPay.
   * - govpay-rt-batch
     - no
     - Recupera le ricevute delle rendicontazioni acquisite che hanno una
       pendenza ma nessun pagamento in GovPay
       (:ref:`inst_componenti_aggiuntivi`).
   * - GovPay (core)
     - no
     - Legge i flussi acquisiti per la riconciliazione e la consultazione
       dalla console; dalla sezione Manutenzione della console il core avvia
       il batch e ne legge lo stato tramite l'API REST del batch.

Configurazione in GovPay
------------------------

Perché il batch acquisisca i flussi di un dominio, in GovPay vanno configurati
(:ref:`inst_componenti_aggiuntivi`):

- **l'acquisizione delle rendicontazioni abilitata sul dominio**: il batch
  elabora solo i domini con ``domini.scarica_fr`` attivo;
- **il connettore FR dell'intermediario**: il batch segue la catena dominio →
  stazione → intermediario → connettore indicato in
  ``intermediari.cod_connettore_fr`` e ne usa URL, autenticazione e timeout
  per chiamare il servizio FDR di pagoPA. Non ci sono proprietà del batch per
  questi valori;
- **il connettore del Giornale degli Eventi**, nelle Impostazioni della
  console, se si vogliono registrare gli eventi del batch
  (:ref:`componenti_gde`);
- **la Base URL del batch**, proposta dall'installer come
  ``http://localhost:10005/api/batch`` e salvata nella proprietà
  ``it.govpay.batch.fdr.endpoint.url`` di ``govpay.properties``: il core la
  usa per avviare il batch e leggerne lo stato dalla console. La porta deve
  essere quella su cui risponde il batch (:ref:`componenti_fdr_configurazione`).

I livelli di log impostati dalla console (riga ``log_level`` della tabella
``configurazione``) raggiungono il batch entro l'intervallo di refresh, senza
riavvio.

.. toctree::
   :caption: Argomenti trattati:
   :maxdepth: 2

   dispiegamento
   configurazione
   docker
   esecuzione
