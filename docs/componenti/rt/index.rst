.. _componenti_rt:

==========================================
Recupero delle Ricevute Telematiche (RT)
==========================================

**govpay-rt-batch** è il batch che recupera da pagoPA le ricevute di pagamento
(RT) che mancano in GovPay e le consegna al core come ``paSendRTV2``, come se
arrivassero dal Nodo dei Pagamenti. Dalla versione 3.10 è l'unico meccanismo
di recupero delle ricevute ed è quindi necessario.

- **Repository:** https://github.com/link-it/govpay-rt-batch
- **README:** `README di govpay-rt-batch <https://github.com/link-it/govpay-rt-batch/blob/3.10.x/README.md>`__
- **Release:** https://github.com/link-it/govpay-rt-batch/releases
- **Immagine Docker:** `linkitaly/govpay-rt-batch <https://hub.docker.com/r/linkitaly/govpay-rt-batch>`_
- **Specifica delle API:** API comune ai batch GovPay, definita in govpay-common:
  `openapi.yaml <https://github.com/link-it/govpay-common/blob/2.0.5/src/main/resources/batch/openapi.yaml>`__
- **Versione prevista dal rilascio:** indicata dalla variabile ``BATCH_RT_VERSION``
  del file ``.env`` dell'esempio descritto in :ref:`inst_container`.

Ruolo
-----

Il batch esegue sul database di GovPay il job Spring Batch ``rtRetrieveJob``,
composto da tre step eseguiti in sequenza a ogni esecuzione:

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Step
     - Cosa fa
   * - ``rtRetrieveTasklet``
     - Recupero automatico: cerca le rendicontazioni degli ultimi
       ``govpay.batch.finestra-temporale`` giorni (default 90) che hanno una
       pendenza ma nessun pagamento in GovPay, scarica la ricevuta dall'API
       pagoPA dei *receipts* e la invia a GovPay.
   * - ``rtRecuperoPuntualeStep``
     - Recupero puntuale: elabora le richieste di recupero inserite da un
       operatore dalla console, senza limite di età del pagamento.
   * - ``rtRecuperoRetentionStep``
     - Cancella le richieste di recupero puntuale già elaborate senza successo
       e più vecchie di ``govpay.batch.recupero-puntuale.retention-giorni``
       giorni (default 7).

Il job si avvia da uno scheduler interno (modalità di default, ogni 2 ore),
una sola volta con il profilo ``cron`` oppure a richiesta con l'API REST del
batch. Le esecuzioni sono coordinate tra più nodi tramite i metadati Spring
Batch sul database. Schedulazione, avvio ed elaborazione sono descritti in
:ref:`componenti_rt_esecuzione`.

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
     - Il batch legge rendicontazioni, pendenze, pagamenti, anagrafica
       (domini, stazioni, intermediari), connettori, configurazione e
       operatori; aggiorna ``rendicontazioni.esegui_recupero_rt`` e scrive e
       cancella le righe di ``rt_recuperi``. Lo schema è creato dagli script di
       installazione di GovPay: il batch non lo crea.
   * - Tabelle Spring Batch
     - sì
     - Metadati delle esecuzioni (``batch_job_*``, ``batch_step_*``), usati
       anche per evitare esecuzioni concorrenti tra nodi
       (:ref:`componenti_rt_dispiegamento`).
   * - API pagoPA dei *receipts* (Biz Events)
     - sì
     - Fornisce la ricevuta con
       ``GET /organizations/{organizationfiscalcode}/receipts/{iur}/paymentoptions/{iuv}``.
       URL e chiave di sottoscrizione sono nel connettore Recupero RT
       dell'intermediario.
   * - Servizio paForNode di GovPay
     - sì
     - Riceve le ricevute recuperate come ``paSendRTV2``, con autenticazione
       Basic (proprietà ``govpay.url``): le API pagoPA del core.
   * - govpay-fdr-batch
     - sì
     - Acquisisce da pagoPA i flussi di rendicontazione da cui parte il
       recupero automatico (:ref:`componenti_fdr`).
   * - Giornale degli Eventi
     - no
     - Riceve gli eventi delle chiamate verso pagoPA e verso GovPay
       (:ref:`componenti_gde`), se il suo connettore è abilitato in GovPay.
       Un GDE non raggiungibile non blocca il batch.

Configurazione in GovPay
------------------------

Perché il batch funzioni, in GovPay vanno configurati:

- il **connettore Recupero RT dell'intermediario**, con la URL e la chiave di
  sottoscrizione dell'API pagoPA dei *receipts*: senza connettore le ricevute
  dei domini dell'intermediario non si recuperano e il recupero automatico
  fallisce;
- un'**utenza** con cui il batch si autentica in Basic sul servizio che riceve
  le ricevute: per il core, ``/govpay-api-pagopa/internal/PagamentiTelematiciCCPservice``
  (proprietà ``govpay.auth.username`` e ``govpay.auth.password``);
- il **connettore del Giornale degli Eventi**, nelle Impostazioni della
  console, se si vogliono registrare gli eventi del batch;
- la **Base URL del Batch Recupero RT** (proprietà
  ``it.govpay.batch.recuperoRT.endpoint.url`` di ``govpay.properties``), che
  GovPay usa per avviare il batch e leggerne lo stato dalla sezione
  Manutenzione della console: ``http://<host>:<porta>/api/batch``. L'installer
  propone ``http://localhost:10006/api/batch``, la porta degli esempi con il
  jar; nel container la porta è ``10001``.

I connettori e la Base URL sono descritti in :ref:`inst_componenti_aggiuntivi`.

.. toctree::
   :caption: Argomenti trattati:
   :maxdepth: 2

   dispiegamento
   configurazione
   docker
   esecuzione
