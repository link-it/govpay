.. _componenti_aca_esecuzione:

Esecuzione ed elaborazione
==========================

Gli esempi usano un batch con lo scheduler interno in ascolto su
``http://localhost:10001`` (container, o jar con ``server.port=10001``); con il
war la base è ``http://<host>:<porta>/govpay-aca-batch``. I dati negli esempi
sono fittizi.

Schedulazione
-------------

Il job ``gpdSenderJob`` si avvia in tre modi:

.. list-table::
   :header-rows: 1
   :widths: 22 30 48

   * - Modalità
     - Come si attiva
     - Comportamento
   * - Scheduler interno
     - default (nessun profilo Spring attivo)
     - Il processo resta attivo ed esegue il job a intervalli fissi: la prima
       volta subito dopo l'avvio (``scheduler.initialDelayString``), poi
       ``scheduler.gpdSenderJob.fixedDelayString`` ms dopo la fine
       dell'esecuzione precedente (10 minuti con il jar,
       ``GOVPAY_ACA_BATCH_INTERVALLO_CRON`` minuti nel container). Espone API
       REST e actuator. Con ``govpay.batch.enabled=false`` lo scheduler non
       avvia il job, che parte solo dall'API REST.
   * - Esecuzione singola
     - profilo ``cron`` (nel container ``GOVPAY_ACA_BATCH_USA_CRON=true``)
     - Esegue il job una volta e termina; la pianificazione è affidata a un
       cron esterno o a un CronJob Kubernetes. Senza server HTTP non ci sono
       API REST né metriche.
   * - Avvio manuale
     - ``GET /api/batch/run``
     - Avvia subito il job, con lo scheduler interno o con il batch su war.
       È la chiamata usata dalla voce *Invia posizioni debitorie ACA* della
       console (:ref:`utente_manutenzione`).

In esecuzione singola l'exit code del processo riporta l'esito:

.. list-table::
   :header-rows: 1
   :widths: 15 85

   * - Exit code
     - Significato
   * - ``0``
     - Job concluso con stato ``COMPLETED``, oppure job già in esecuzione su
       questo o su un altro nodo: in questo caso il processo termina senza
       avviarlo.
   * - ``1``
     - Job fallito, fermato o abbandonato, job non avviabile, oppure
       esecuzione bloccata che non si è riusciti a superare.

Avvio manuale via REST
----------------------

Con lo scheduler interno il batch espone sotto ``/api/batch`` l'API comune ai
batch GovPay. Non ha autenticazione: va esposta solo sulla rete interna.

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - Metodo e path
     - Descrizione
   * - ``GET /api/batch/run``
     - Avvia il job in modo asincrono: ``202`` senza corpo, oppure ``409`` se
       è già in avvio o in esecuzione.
   * - ``GET /api/batch/run?force=true``
     - Abbandona l'esecuzione in corso e avvia il job.
   * - ``GET /api/batch/status``
     - Stato corrente del job.
   * - ``GET /api/batch/lastExecution``
     - Ultima esecuzione conclusa.
   * - ``GET /api/batch/nextExecution``
     - Prossima esecuzione stimata.
   * - ``GET /api/batch/info``
     - Nome e descrizione del batch.
   * - ``GET /api/batch/executions``
     - Elenco paginato delle esecuzioni.
   * - ``GET /api/batch/executions/{executionId}``
     - Dettaglio di un'esecuzione.
   * - ``DELETE /api/batch/executions/{executionId}``
     - Richiede l'arresto di un'esecuzione in corso: ``202``, ``404`` se non
       esiste, ``409`` se non è in corso.
   * - ``GET /api/batch/cache/clear``
     - Svuota la cache dei connettori.

Avvio:

.. code-block:: bash

   curl -i http://localhost:10001/api/batch/run

.. code-block:: http

   HTTP/1.1 202

Se il job è già in esecuzione la risposta è un ``application/problem+json``
con il nodo che lo sta eseguendo:

.. code-block:: json

   {
     "title": "Conflitto",
     "status": 409,
     "detail": "Il job gpdSenderJob è già in esecuzione (JobExecution ID: 42, Cluster: 172.18.0.7). Usa il parametro force=true per terminarlo forzatamente."
   }

Un'esecuzione senza aggiornamenti da più di
``govpay.batch.stale-threshold-minutes`` minuti è considerata bloccata: viene
abbandonata e il job riparte senza bisogno di ``force``. ``force=true`` va
usato solo quando si è certi che l'esecuzione in corso non stia più lavorando.

Stato corrente:

.. code-block:: bash

   curl http://localhost:10001/api/batch/status

.. code-block:: json

   {
     "running": true,
     "executionId": 43,
     "clusterId": "172.18.0.7",
     "startTime": "2026-12-16T10:20:00.123",
     "runningSeconds": 12,
     "status": "STARTED",
     "currentStep": "spedizionePendenzeStep"
   }

A job fermo la risposta è ``{"running": false}``.

Ultima esecuzione conclusa:

.. code-block:: bash

   curl http://localhost:10001/api/batch/lastExecution

.. code-block:: json

   {
     "executionId": 42,
     "clusterId": "172.18.0.7",
     "startTime": "2026-12-16T10:10:00.045",
     "endTime": "2026-12-16T10:10:03.512",
     "durationSeconds": 3,
     "status": "COMPLETED",
     "exitCode": "COMPLETED",
     "exitDescription": "",
     "triggerType": "SCHEDULED"
   }

``triggerType`` vale ``SCHEDULED`` per gli avvii dello scheduler e del profilo
``cron``, ``MANUAL`` per quelli via REST.

Prossima esecuzione:

.. code-block:: bash

   curl http://localhost:10001/api/batch/nextExecution

.. code-block:: json

   {
     "schedulingMode": "scheduler",
     "nextExecutionTime": "2026-12-16T10:20:03.512",
     "intervalMillis": 600000,
     "intervalFormatted": "10 minuti",
     "lastCompletedTime": "2026-12-16T10:10:03.512"
   }

Elenco delle esecuzioni, dalla più recente; parametri facoltativi ``stato``
(uno o più stati Spring Batch separati da virgola, per esempio
``FAILED,ABANDONED``), ``dataInizioMin`` e ``dataInizioMax`` (data e ora con
fuso orario), ``page`` (da 1), ``limit`` (default 10) e ``total=true`` per il
conteggio totale:

.. code-block:: bash

   curl 'http://localhost:10001/api/batch/executions?stato=FAILED&limit=2&total=true'

.. code-block:: json

   {
     "results": [
       {
         "executionId": 37,
         "status": "FAILED",
         "startTime": "2026-12-16T09:20:00.010",
         "endTime": "2026-12-16T09:20:31.877",
         "triggerType": "SCHEDULED"
       }
     ],
     "page": 1,
     "limit": 2,
     "hasNextPage": false,
     "totalResults": 1,
     "totalPages": 1
   }

Dopo una modifica al connettore ACA di un intermediario, se il batch tiene in
cache i connettori (``govpay.client.cache.enabled=true``), la cache si svuota
con:

.. code-block:: bash

   curl http://localhost:10001/api/batch/cache/clear

Elaborazione
------------

Il job ha un solo step chunk-oriented, registrato nei metadati Spring Batch
come ``spedizionePendenzeStep``.

1. **Lettura.** Il batch legge dalla vista ``v_versamenti_gpd`` le pendenze:

   - in stato ``NON_ESEGUITO`` o ``ANNULLATO``;
   - con ``data_ultima_modifica_aca`` compresa tra l'inizio del giorno di
     ``numeroGiorni`` giorni fa
     (``it.govpay.gpd.batch.dbreader.sogliaTemporaleRicercaPendenze.numeroGiorni``,
     default 7) e il momento dell'esecuzione: una pendenza con data di
     pubblicazione futura, per cui il core posticipa la data di ultima
     modifica, viene inviata solo da quella data;
   - mai comunicate, oppure modificate dopo ``data_ultima_comunicazione_aca``.

   Le pendenze sono lette a gruppi di ``chunk-size`` (default 10), ciascuno
   in una transazione.

2. **Invio al GPD.** Per ogni pendenza il batch ricava il connettore ACA
   dell'intermediario del dominio e chiama il GPD; la posizione debitoria è
   identificata dallo IUPD, composto da codice del dominio, codice
   dell'applicazione e identificativo della pendenza.

   .. list-table::
      :header-rows: 1
      :widths: 30 70

      * - Pendenza
        - Operazioni sul GPD
      * - Mai comunicata
        - ``POST`` della posizione (``createPosition``), poi lettura dello
          stato; se la posizione è in ``DRAFT``, anche quando esisteva già
          (``409``), la pubblica con ``POST .../publish``.
      * - ``NON_ESEGUITO`` già comunicata
        - ``PUT`` della posizione con pubblicazione (``updatePosition``).
      * - ``ANNULLATO`` già comunicata
        - ``PUT`` della posizione senza pubblicazione, che la riporta in
          ``DRAFT``.

   Il campo ``payStandIn`` della posizione vale
   ``it.govpay.gpd.standIn.enabled`` (default ``true``).

3. **Aggiornamento di GovPay.** Per le pendenze concluse il batch imposta
   ``versamenti.data_ultima_comunicazione_aca`` all'istante di avvio
   dell'esecuzione.

Esito per pendenza:

.. list-table::
   :header-rows: 1
   :widths: 50 50

   * - Caso
     - Esito
   * - Invio riuscito
     - Pendenza segnata come comunicata.
   * - Pendenza senza IUV, con scadenza passata o con metadati non leggibili
     - Non inviata, segnata come comunicata; il GDE registra un evento ``KO``.
   * - ``404`` o ``409`` sull'aggiornamento
     - Posizione inesistente o già chiusa sul GPD: segnata come comunicata.
   * - ``403`` (Ente non abilitato)
     - Con ``it.govpay.gpd.batch.policy.scarta.403.enabled=false`` (default)
       resta da inviare ed è ripresa all'esecuzione successiva; con ``true``
       è segnata come comunicata.
   * - Errore di rete, ``5xx`` o altri errori del GPD
     - Resta da inviare ed è ripresa all'esecuzione successiva.

Una pendenza modificata di nuovo in GovPay dopo la comunicazione torna tra
quelle da inviare, purché entro la finestra di ``numeroGiorni`` giorni.

Eventi nel Giornale degli Eventi
--------------------------------

Ogni chiamata al GPD produce un evento con richiesta, risposta ed esito, se il
connettore del Giornale degli Eventi è abilitato in GovPay
(:ref:`componenti_aca_configurazione`). Gli eventi hanno componente
``API_PAGOPA``, categoria ``INTERFACCIA`` e ruolo ``CLIENT``, riportano
dominio, IUV, applicazione e pendenza e il cluster-id del nodo, e sono
consultabili dalla console (:ref:`utente_giornale`).

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - Tipo evento
     - Chiamata al GPD
   * - ``createPosition``
     - ``POST /organizations/{organizationfiscalcode}/debtpositions``
   * - ``updatePosition``
     - ``PUT /organizations/{organizationfiscalcode}/debtpositions/{iupd}``
   * - ``publishPosition``
     - ``POST /organizations/{organizationfiscalcode}/debtpositions/{iupd}/publish``
   * - ``getOrganizationDebtPositionByIUPD``
     - ``GET /organizations/{organizationfiscalcode}/debtpositions/{iupd}``

Gli eventi sono inviati in modo asincrono: un GDE lento o non raggiungibile
non rallenta né blocca l'elaborazione, ma gli eventi non consegnati vanno
persi.

Monitoraggio
------------

Con lo scheduler interno gli endpoint actuator rispondono di default sulla
porta del servizio:

.. code-block:: bash

   curl http://localhost:10001/actuator/health       # stato, compresa la connessione al database
   curl http://localhost:10001/actuator/prometheus   # metriche in formato Prometheus

Il servizio non ha autenticazione, quindi anche ``/actuator/prometheus``
risponde a chiunque raggiunga la porta. In produzione conviene spostare gli
endpoint actuator su una porta dedicata con ``management.server.port`` (nel
container ``MANAGEMENT_SERVER_PORT``), raggiungibile solo dalla rete di
monitoraggio.

Oltre alle metriche standard di Spring Boot e Spring Batch
(``spring_batch_*``), il batch pubblica le metriche di esecuzione del job:

.. list-table::
   :header-rows: 1
   :widths: 45 55

   * - Serie
     - Cosa indica
   * - ``govpay_batch_job_seconds_*``
     - Durata ed esito (``esito``) delle esecuzioni concluse, per provenienza
       (``trigger``: ``SCHEDULED``, ``MANUAL``).
   * - ``govpay_batch_job_active_seconds_*``
     - Esecuzioni in corso e da quanto.
   * - ``govpay_batch_job_last_success_timestamp_seconds``,
       ``govpay_batch_job_last_failure_timestamp_seconds``
     - Istante dell'ultimo successo e dell'ultimo fallimento.
   * - ``govpay_batch_schedule_ticks_total``
     - Tentativi di avvio, per esito del controllo (``esito_tick``, per
       esempio ``RUNNING_ON_OTHER_NODE``).
   * - ``govpay_batch_schedule_interval_seconds``
     - Intervallo previsto tra due esecuzioni (``tipo="fixedDelay"``).
   * - ``govpay_batch_stale_threshold_seconds``
     - Soglia oltre la quale un'esecuzione è considerata bloccata.

Il job è nel tag ``job_name`` (``gpdSenderJob``). Tutte le metriche hanno il
tag ``nodo``, uguale al cluster-id del nodo, e
``application="govpay-aca-batch"``. Nel container il cluster-id è l'indirizzo
IP, quindi dopo un riavvio le serie hanno un ``nodo`` nuovo: le query che non
riguardano un nodo specifico vanno aggregate, per esempio con
``sum without (nodo, instance)``. Tag, proprietà e query PromQL per gli
allarmi sono descritti nel `README di govpay-common
<https://github.com/link-it/govpay-common#metriche-di-esecuzione-dei-batch>`__.

Esempio di configurazione di Prometheus, con gli endpoint actuator sulla porta
dedicata ``9090``:

.. code-block:: yaml

   scrape_configs:
     - job_name: govpay-aca-batch
       metrics_path: /actuator/prometheus
       static_configs:
         - targets: ["aca-batch-nodo1:9090", "aca-batch-nodo2:9090"]

In esecuzione singola non c'è server HTTP e il processo termina a fine job,
prima di qualsiasi scrape: l'esito si ricava dall'exit code, dai log e dalle
tabelle Spring Batch.

Più nodi
--------

Più istanze del batch collegate allo stesso database non eseguono mai
``gpdSenderJob`` in contemporanea:

- prima di ogni avvio, dello scheduler, del profilo ``cron`` o via REST, il
  batch controlla nei metadati Spring Batch se c'è un'esecuzione in corso;
- se l'esecuzione è su un altro nodo, lo scheduler salta il giro, il profilo
  ``cron`` termina con exit code ``0`` e l'API REST risponde ``409``
  indicando il nodo; le metriche contano il tentativo in
  ``govpay_batch_schedule_ticks_total`` con ``esito_tick="RUNNING_ON_OTHER_NODE"``;
- un'esecuzione bloccata da più di ``govpay.batch.stale-threshold-minutes``
  minuti, per esempio perché il nodo che la eseguiva è caduto, viene
  abbandonata e il job riparte sul nodo che la rileva.

Perché il nodo sia riconoscibile in log, API e metriche, ogni istanza deve
avere un ``it.govpay.gpd.batch.clusterId`` diverso
(:ref:`componenti_aca_dispiegamento`, sezione *Più nodi*). Lo scheduler di
ogni nodo continua a tentare l'avvio a ogni intervallo, quindi il job gira su
quello che lo trova libero per primo.
