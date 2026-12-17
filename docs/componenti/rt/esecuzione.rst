.. _componenti_rt_esecuzione:

Esecuzione ed elaborazione
==========================

Gli esempi usano un batch in ascolto su ``http://localhost:10001`` (container;
con il jar la porta è quella di ``server.port``); con il war la base è
``http://<host>:<porta>/govpay-rt-batch``. I dati negli esempi sono fittizi.

Modalità di esecuzione
----------------------

.. list-table::
   :header-rows: 1
   :widths: 20 30 50

   * - Modalità
     - Come si attiva
     - Comportamento
   * - Scheduler interno
     - default (nessun profilo)
     - Il processo resta attivo, esegue ``rtRetrieveJob`` ed espone l'API REST
       e gli endpoint actuator.
   * - Esecuzione singola
     - ``--spring.profiles.active=cron`` (nel container
       ``GOVPAY_RT_BATCH_USA_CRON=true``)
     - Esegue ``rtRetrieveJob`` una volta e termina: la pianificazione è
       affidata a un cron esterno.

Con lo scheduler interno la prima esecuzione parte subito dopo l'avvio
(``scheduler.initialDelayString``, 1 ms) e le successive dopo
``scheduler.rtRetrieveJob.fixedDelayString`` ms dalla fine della precedente: 2
ore di default, nel container ``GOVPAY_RT_BATCH_INTERVALLO_CRON`` minuti. Con
``govpay.batch.enabled=false`` lo scheduler non avvia il job, che resta
avviabile via REST.

Nell'esecuzione singola l'exit code del processo indica l'esito:

.. list-table::
   :header-rows: 1
   :widths: 15 85

   * - Exit code
     - Significato
   * - ``0``
     - Job completato (``COMPLETED``), oppure non avviato perché già in
       esecuzione su questo o su un altro nodo.
   * - ``1``
     - Job terminato con uno stato diverso da ``COMPLETED`` (per esempio
       ``FAILED``), job non avviabile, oppure esecuzione bloccata che non è
       stato possibile superare.

Un exit code ``0`` non distingue quindi un job completato da uno saltato:
l'esito va letto nei log o nelle tabelle Spring Batch. Esempio di pianificazione
ogni due ore in ``/etc/cron.d/govpay-rt``, con la disposizione dei file del
servizio systemd (:ref:`componenti_rt_dispiegamento`):

.. code-block:: text

   0 */2 * * * govpay /usr/bin/java -Dloader.path=/opt/govpay-rt/jdbc-drivers -jar /opt/govpay-rt/govpay-rt-batch.jar --spring.config.additional-location=optional:file:/etc/govpay-rt/ --spring.profiles.active=cron

Avvio manuale via REST
----------------------

Con lo scheduler interno il batch espone sotto ``/api/batch`` l'API comune ai
batch GovPay, la stessa usata da GovPay per avviare il batch e leggerne lo
stato. La specifica è nell'`openapi.yaml di govpay-common
<https://github.com/link-it/govpay-common/blob/2.0.5/src/main/resources/batch/openapi.yaml>`__.

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - Metodo e path
     - Descrizione
   * - ``GET /api/batch/run``
     - Avvia ``rtRetrieveJob`` in modo asincrono: ``202``, oppure ``409`` se è
       già in esecuzione.
   * - ``GET /api/batch/run?force=true``
     - Avvia ``rtRetrieveJob`` anche se risulta un'esecuzione in corso, che
       viene abbandonata.
   * - ``GET /api/batch/status``
     - Stato corrente di ``rtRetrieveJob``.
   * - ``GET /api/batch/lastExecution``
     - Ultima esecuzione conclusa.
   * - ``GET /api/batch/nextExecution``
     - Prossima esecuzione stimata.
   * - ``GET /api/batch/info``
     - Nome e descrizione del batch.
   * - ``GET /api/batch/executions``
     - Elenco paginato delle esecuzioni, dalla più recente.
   * - ``GET /api/batch/executions/{executionId}``
     - Dettaglio di un'esecuzione.
   * - ``DELETE /api/batch/executions/{executionId}``
     - Richiede l'arresto di un'esecuzione in corso.
   * - ``GET /api/batch/cache/clear``
     - Svuota la cache dei connettori e dei client verso pagoPA.

.. warning::

   L'API non ha autenticazione: chiunque raggiunga la porta può avviare o
   fermare il batch. Va esposta solo sulla rete interna.

Avvio
~~~~~

.. code-block:: bash

   curl -i http://localhost:10001/api/batch/run

Il job parte in background e il servizio risponde subito, senza corpo:

.. code-block:: http

   HTTP/1.1 202

Se il job è già in esecuzione la risposta è un errore in formato Problem
Details (RFC 7807):

.. code-block:: json

   {
     "title": "Conflitto",
     "status": 409,
     "detail": "Il job rtRetrieveJob è già in esecuzione (JobExecution ID: 42, Cluster: 172.18.0.7). Usa il parametro force=true per terminarlo forzatamente."
   }

``force=true`` abbandona l'esecuzione in corso e ne avvia una nuova: va usato
solo quando l'esecuzione risulta bloccata. Un'esecuzione senza aggiornamenti da
più di ``govpay.batch.stale-threshold-minutes`` minuti è comunque considerata
bloccata e superata anche senza ``force``.

Stato e ultime esecuzioni
~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   curl http://localhost:10001/api/batch/status

Con il job fermo:

.. code-block:: json

   { "running": false }

Con il job in esecuzione, con il nodo e lo step corrente:

.. code-block:: json

   {
     "running": true,
     "executionId": 42,
     "clusterId": "172.18.0.7",
     "startTime": "2026-12-16T10:00:00.412",
     "runningSeconds": 35,
     "status": "STARTED",
     "currentStep": "rtRecuperoPuntualeStep"
   }

L'ultima esecuzione conclusa, con esito, durata e provenienza (``SCHEDULED`` o
``MANUAL``):

.. code-block:: bash

   curl http://localhost:10001/api/batch/lastExecution

.. code-block:: json

   {
     "executionId": 41,
     "clusterId": "172.18.0.7",
     "startTime": "2026-12-16T08:00:00.105",
     "endTime": "2026-12-16T08:00:12.871",
     "durationSeconds": 12,
     "status": "COMPLETED",
     "exitCode": "COMPLETED",
     "triggerType": "SCHEDULED"
   }

La prossima esecuzione stimata dello scheduler interno:

.. code-block:: bash

   curl http://localhost:10001/api/batch/nextExecution

.. code-block:: json

   {
     "schedulingMode": "scheduler",
     "nextExecutionTime": "2026-12-16T10:00:12.871",
     "intervalMillis": 7200000,
     "intervalFormatted": "2 ore",
     "lastCompletedTime": "2026-12-16T08:00:12.871"
   }

Lo storico delle esecuzioni accetta i parametri ``stato`` (uno o più stati
Spring Batch separati da virgola, per esempio ``FAILED,UNKNOWN``),
``dataInizioMin`` e ``dataInizioMax`` (data e ora con fuso orario), ``page``
(da 1), ``limit`` (default 10) e ``total=true`` per avere anche il totale:

.. code-block:: bash

   curl 'http://localhost:10001/api/batch/executions?stato=FAILED&limit=5&total=true'

.. code-block:: json

   {
     "results": [
       {
         "executionId": 38,
         "status": "FAILED",
         "startTime": "2026-12-15T22:00:00.230",
         "endTime": "2026-12-15T22:00:03.914",
         "triggerType": "SCHEDULED"
       }
     ],
     "page": 1,
     "limit": 5,
     "hasNextPage": false,
     "totalResults": 1,
     "totalPages": 1
   }

Il dettaglio di un'esecuzione (``GET /api/batch/executions/38``) ha gli stessi
campi di ``lastExecution``; in ``exitDescription`` c'è il motivo del
fallimento, troncato a 500 caratteri.

Arresto e cache
~~~~~~~~~~~~~~~

.. code-block:: bash

   # richiede l'arresto di un'esecuzione in corso: 202, 404 se non esiste, 409 se non è in corso
   curl -i -X DELETE http://localhost:10001/api/batch/executions/42

   # svuota la cache dei connettori, dopo una modifica del connettore Recupero RT in GovPay
   curl http://localhost:10001/api/batch/cache/clear

L'arresto è cooperativo: l'esecuzione termina al primo punto utile. La pulizia
della cache risponde con il testo ``Cache connettori svuotata``.

Elaborazione
------------

Ogni esecuzione di ``rtRetrieveJob`` esegue in sequenza il recupero automatico,
il recupero puntuale e la retention. Ogni chiamata, verso pagoPA e verso
GovPay, è registrata nel Giornale degli Eventi, se il suo connettore è
abilitato. Il log riporta all'inizio e alla fine di ogni esecuzione un
riepilogo con lo stato finale e la durata.

Recupero automatico
~~~~~~~~~~~~~~~~~~~

Lo step ``rtRetrieveTasklet`` elabora una rendicontazione per transazione:

1. seleziona le rendicontazioni collegate a un singolo versamento, senza
   pagamento, con ``esegui_recupero_rt`` vero e data entro
   ``govpay.batch.finestra-temporale`` giorni. Le rendicontazioni sono
   acquisite da govpay-fdr-batch;
2. risale a dominio, stazione e intermediario, chiama l'API pagoPA dei
   *receipts* con il connettore Recupero RT dell'intermediario e, se la
   ricevuta c'è, la invia a GovPay con ``paSendRTV2``;
3. imposta ``esegui_recupero_rt`` a falso, anche quando l'invio a GovPay non
   riesce, salvo quando pagoPA risponde ``404`` (ricevuta non ancora
   disponibile): in quel caso la rendicontazione resta candidata ed è ritentata
   alle esecuzioni successive, finché esce dalla finestra temporale.

Un errore diverso dal ``404`` nella chiamata a pagoPA (per esempio ``429`` o
``5xx``) o un dominio senza stazione, intermediario o connettore Recupero RT
fanno fallire lo step e l'esecuzione: gli step successivi non vengono eseguiti,
e la rendicontazione e quelle non ancora elaborate sono riprese all'esecuzione
successiva. Le rendicontazioni uscite dalla finestra temporale e ancora da
recuperare non sono più ritentate: il batch ne scrive il numero nel log.

Recupero puntuale
~~~~~~~~~~~~~~~~~

Lo step ``rtRecuperoPuntualeStep`` elabora le richieste di recupero inserite
da un operatore dalla console (tabella ``rt_recuperi``, righe con ``esito``
nullo), senza limite di età del pagamento. Ogni richiesta è elaborata in modo
indipendente, con fino a ``govpay.batch.recupero-puntuale.max-retries``
tentativi verso pagoPA, con attesa crescente da 2 a 10 secondi:

.. list-table::
   :header-rows: 1
   :widths: 55 45

   * - Risultato
     - Effetto sulla richiesta
   * - Ricevuta recuperata e accettata da GovPay (anche
       ``PAA_RECEIPT_DUPLICATA``)
     - Cancellata.
   * - Ricevuta non disponibile su pagoPA (``404``)
     - ``esito = NON_DISPONIBILE``
   * - Marca da bollo senza allegato nella ricevuta di pagoPA
     - ``esito = MBT_ALLEGATO_MANCANTE``
   * - Configurazione mancante, errore dopo i tentativi, invio a GovPay
       fallito
     - ``esito = ERRORE``

L'invio a GovPay porta l'header ``GOVPAY-ON-BEHALF-OF`` con il principal
dell'operatore che ha chiesto il recupero. La console legge l'esito dalla
richiesta.

Retention
~~~~~~~~~

Lo step ``rtRecuperoRetentionStep`` cancella le richieste di recupero puntuale
con ``esito`` valorizzato e ultimo tentativo più vecchio di
``govpay.batch.recupero-puntuale.retention-giorni`` giorni, e scrive nel log
quante ne ha eliminate.

Più nodi
--------

Su più nodi collegati allo stesso database ``rtRetrieveJob`` gira su un solo
nodo alla volta:

- lo scheduler interno di ogni nodo, prima di avviare il job, controlla i
  metadati Spring Batch: se il job è in esecuzione su un altro nodo salta il
  turno (esito ``RUNNING_ON_OTHER_NODE`` nella metrica
  ``govpay_batch_schedule_ticks_total``);
- l'avvio via REST risponde ``409`` indicando il nodo che sta eseguendo il job;
- un'esecuzione rimasta ``STARTED`` senza aggiornamenti da più di
  ``govpay.batch.stale-threshold-minutes`` minuti, per esempio perché il nodo
  si è fermato, è considerata bloccata e viene abbandonata dal primo avvio
  successivo.

Perché il nodo indicato sia quello reale, ogni nodo deve avere un
``govpay.batch.cluster-id`` diverso (:ref:`componenti_rt_dispiegamento`).

Metriche e monitoraggio
-----------------------

Con lo scheduler interno l'health check e le metriche Prometheus rispondono
sulla porta del servizio, o su ``management.server.port`` se configurata:

.. code-block:: bash

   curl http://localhost:10001/actuator/health       # stato, compresa la connessione al database
   curl http://localhost:10001/actuator/prometheus   # metriche in formato Prometheus

Oltre alle metriche standard di Spring Boot e Spring Batch (``spring_batch_*``),
il batch pubblica le metriche di esecuzione del job:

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
     - Intervallo previsto tra due esecuzioni (``tipo="fixedDelay"``, ``7200``
       secondi di default).
   * - ``govpay_batch_stale_threshold_seconds``
     - Soglia oltre la quale un'esecuzione è considerata bloccata.

Il job è nel tag ``job_name`` (``rtRetrieveJob``). Tutte le metriche hanno il
tag ``nodo``, uguale al cluster-id del nodo, oltre ad
``application="govpay-rt-batch"``. Nel container il cluster-id è l'indirizzo
IP, quindi dopo un riavvio le serie hanno un ``nodo`` nuovo: le query che non
riguardano un nodo specifico vanno aggregate, per esempio con
``sum without (nodo, instance)``. Tag, proprietà e query PromQL per gli
allarmi sono descritti nelle `metriche di esecuzione dei batch
<https://github.com/link-it/govpay-common#metriche-di-esecuzione-dei-batch>`__
del README di govpay-common.

Esempio di configurazione di Prometheus, con gli endpoint actuator sulla porta
dedicata ``9090``:

.. code-block:: yaml

   scrape_configs:
     - job_name: govpay-rt-batch
       metrics_path: /actuator/prometheus
       static_configs:
         - targets: ["rt-batch-nodo1:9090", "rt-batch-nodo2:9090"]

Nell'esecuzione singola non c'è server HTTP e il processo termina a fine job,
prima di qualsiasi raccolta: le metriche non sono disponibili e l'esito si
ricava dall'exit code, dai log e dalle tabelle Spring Batch.
