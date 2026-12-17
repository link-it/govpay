.. _componenti_notify:

==================================================
Notifica delle rendicontazioni all'Ente Creditore
==================================================

**govpay-notify-batch** è il batch che notifica alle applicazioni dell'Ente
Creditore le rendicontazioni acquisite da pagoPA che non hanno un pagamento in
GovPay e, se abilitato, spedisce alle applicazioni le ricevute di pagamento
(RT) in coda nella tabella ``notifiche``.

- **Repository:** https://github.com/link-it/govpay-notify-batch
- **README:** `README di govpay-notify-batch <https://github.com/link-it/govpay-notify-batch/blob/3.10.x/README.md>`__
- **Release:** https://github.com/link-it/govpay-notify-batch/releases
- **Immagine Docker:** `linkitaly/govpay-notify-batch <https://hub.docker.com/r/linkitaly/govpay-notify-batch>`_
- **Specifica delle API:** API comune ai batch GovPay, definita in govpay-common:
  `openapi.yaml <https://github.com/link-it/govpay-common/blob/2.0.5/src/main/resources/batch/openapi.yaml>`__
- **Versione prevista dal rilascio:** indicata dalla variabile ``BATCH_NOTIFY_VERSION``
  del file ``.env`` dell'esempio descritto in :ref:`inst_container`.

Ruolo
-----

Il batch esegue sul database di GovPay due job Spring Batch indipendenti, ognuno
composto da un solo step:

.. list-table::
   :header-rows: 1
   :widths: 18 17 65

   * - Job
     - Default
     - Cosa fa
   * - ``rtNotifyJob``
     - attivo, ogni 2 ore
     - Cerca le rendicontazioni dei flussi acquisiti negli ultimi
       ``govpay.batch.finestra-temporale`` giorni (default 90) che hanno una
       pendenza ma nessun pagamento in GovPay e non sono ancora state
       notificate, e le invia all'applicazione proprietaria della pendenza con
       ``POST /rendicontazioni`` dell'API di integrazione dell'Ente.
   * - ``rtSendJob``
     - disattivo
     - Spedisce le ricevute di pagamento in coda nella tabella ``notifiche``
       (tipo ``RICEVUTA``, stato ``DA_SPEDIRE``) con
       ``PUT /ricevute/{idDominio}/{iuv}/{idRicevuta}``, con nuovi tentativi a
       intervalli crescenti, come il thread di spedizione delle notifiche del
       core GovPay. Si abilita con ``govpay.batch.rt-send.enabled=true``.

L'endpoint dell'Ente si ricava dal connettore di integrazione dell'applicazione,
configurato in GovPay: il batch supporta solo i connettori con versione API
``REST_2``.

I job si avviano da uno scheduler interno (modalità di default), una sola volta
con il profilo ``cron`` (solo ``rtNotifyJob``) oppure a richiesta con l'API
REST del batch. Le esecuzioni sono coordinate tra più nodi tramite i metadati
Spring Batch sul database. Schedulazione, avvio ed elaborazione sono descritti
in :ref:`componenti_notify_esecuzione`.

.. warning::

   L'API REST e gli endpoint actuator non applicano autenticazione: la porta
   del batch va esposta solo sulla rete interna dei componenti GovPay.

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
     - Il batch legge ``fr``, ``rendicontazioni``, ``rpt``, ``versamenti``,
       ``singoli_versamenti``, ``applicazioni``, ``domini``, ``connettori`` e
       ``configurazione``; aggiorna ``rendicontazioni.notifica_inviata`` e lo
       stato delle righe di ``notifiche``. Lo schema è creato dagli script di
       installazione di GovPay: il batch non lo crea.
   * - Tabelle Spring Batch
     - sì
     - Metadati delle esecuzioni (``batch_job_*``, ``batch_step_*``), usati
       anche per evitare esecuzioni concorrenti tra nodi
       (:ref:`componenti_notify_dispiegamento`).
   * - API di integrazione dell'Ente
     - sì
     - Servizio dell'applicazione che riceve rendicontazioni e ricevute. URL,
       autenticazione e versione (``REST_2``) sono nel connettore di
       integrazione dell'applicazione.
   * - govpay-fdr-batch
     - sì
     - Acquisisce da pagoPA i flussi di rendicontazione (``fr``,
       ``rendicontazioni``) che ``rtNotifyJob`` notifica
       (:ref:`componenti_fdr`).
   * - govpay-rt-batch
     - sì
     - Recupera le ricevute mancanti delle rendicontazioni
       (:ref:`componenti_rt`). ``rtNotifyJob`` considera solo le
       rendicontazioni per cui il recupero della ricevuta non è più previsto
       (``esegui_recupero_rt`` falso).
   * - Core GovPay
     - no
     - Accoda in ``notifiche`` le ricevute che ``rtSendJob`` spedisce, con la
       stessa logica di stati e tentativi del proprio thread di spedizione
       delle notifiche.
   * - Giornale degli Eventi
     - no
     - Riceve gli eventi delle chiamate di entrambi i job verso l'Ente
       (:ref:`componenti_gde`), se il suo connettore è abilitato in GovPay.
       Un GDE non raggiungibile non blocca il batch.

Le modifiche ai livelli di log fatte dalla console (riga ``log_level`` della
tabella ``configurazione``) raggiungono il batch entro l'intervallo di refresh,
senza riavvio.

Configurazione in GovPay
------------------------

Perché il batch funzioni, in GovPay vanno configurati:

- il **connettore di integrazione dell'applicazione** proprietaria delle
  pendenze (sezione API Integrazione dell'applicazione,
  :ref:`govpay_configurazione_applicazioni`), con la URL dell'API
  dell'Ente, l'autenticazione e la versione API ``REST_2``: senza connettore,
  o con un'altra versione, le rendicontazioni dell'applicazione non sono
  notificate e le sue ricevute non sono spedite;
- il **connettore del Giornale degli Eventi**, nelle Impostazioni della
  console, se si vogliono registrare gli eventi del batch;
- la **Base URL del Batch Notifica Rendicontazioni** (proprietà
  ``it.govpay.batch.notifica.endpoint.url`` di ``govpay.properties``), che
  GovPay usa per avviare il batch e leggerne lo stato dalla sezione
  Manutenzione della console: ``http://<host>:<porta>/api/batch``.
  L'installer propone ``http://localhost:10009/api/batch``, la porta degli
  esempi con il jar; nel container la porta è ``10001``.

I connettori e la Base URL sono descritti in :ref:`inst_componenti_aggiuntivi`.

.. toctree::
   :caption: Argomenti trattati:
   :maxdepth: 2

   dispiegamento
   configurazione
   docker
   esecuzione
