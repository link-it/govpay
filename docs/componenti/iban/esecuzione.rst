.. _componenti_iban_esecuzione:

Esecuzione ed elaborazione
==========================

Gli esempi usano un batch in ascolto su ``http://localhost:10001``
(container); con il jar la porta predefinita è ``8080``, con il war la base è
``http://<host>:<porta>/govpay-iban-batch``. I dati negli esempi sono fittizi.

Schedulazione
-------------

.. list-table::
   :header-rows: 1
   :widths: 25 30 45

   * - Modalità
     - Come si attiva
     - Comportamento
   * - Scheduler interno
     - default (nessun profilo)
     - Il processo resta attivo, esegue ``ibanCheckJob`` subito dopo l'avvio
       e poi a ogni intervallo ``scheduler.ibanCheckJob.fixedDelayString``
       (2 ore), ed espone API REST e actuator.
   * - Esecuzione singola
     - ``--spring.profiles.active=cron``; nel container
       ``GOVPAY_IBAN_BATCH_USA_CRON=true``
     - Esegue ``ibanCheckJob`` una volta e termina, senza server HTTP: la
       pianificazione è affidata a un cron esterno.

L'intervallo dello scheduler interno decorre dalla fine di un'esecuzione
all'avvio della successiva. Con ``govpay.batch.enabled=false`` lo scheduler
non avvia il job e restano disponibili l'avvio via REST e il profilo
``cron``.

Codice di uscita dell'esecuzione singola:

.. list-table::
   :header-rows: 1
   :widths: 15 85

   * - Codice
     - Quando
   * - ``0``
     - Il job è terminato ``COMPLETED``, oppure è già in esecuzione su un
       altro nodo o sul nodo stesso e non è stato avviato.
   * - ``1``
     - Il job è fallito, è stato fermato o non è stato possibile avviarlo,
       oppure un'esecuzione bloccata non si è potuta superare.

Esempio di pianificazione con cron, ogni giorno alle 6:

.. code-block:: text

   0 6 * * * govpay /usr/bin/java -Dloader.path=/opt/govpay-iban/jdbc-drivers -jar /opt/govpay-iban/govpay-iban-batch.jar --spring.config.additional-location=optional:file:/etc/govpay-iban/ --spring.profiles.active=cron

Avvio manuale via REST
----------------------

Con lo scheduler interno il batch espone, sotto ``/api/batch``, l'API comune
ai batch GovPay. Non ha autenticazione: va esposta solo sulla rete interna.

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - Metodo e path
     - Descrizione
   * - ``GET /api/batch/run``
     - Avvia ``ibanCheckJob`` in modo asincrono: ``202``, oppure ``409`` se è
       già in esecuzione.
   * - ``GET /api/batch/run?force=true``
     - Termina l'esecuzione in corso, se c'è, e avvia il job.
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
     - Richiede l'arresto di un'esecuzione: ``202``; ``409`` se non è in
       corso, ``404`` se non esiste.
   * - ``GET /api/batch/cache/clear``
     - Svuota la cache dei connettori e dei client verso pagoPA.

Avvio:

.. code-block:: bash

   curl -i http://localhost:10001/api/batch/run

Il job parte in background e il servizio risponde ``202`` senza corpo. Se il
job è già in esecuzione la risposta è ``409``, in formato
``application/problem+json``:

.. code-block:: json

   {
     "title": "Conflitto",
     "status": 409,
     "detail": "Il job ibanCheckJob è già in esecuzione (JobExecution ID: 42, Cluster: 172.18.0.7). Usa il parametro force=true per terminarlo forzatamente."
   }

Con ``force=true`` l'esecuzione in corso viene abbandonata e il job riavviato;
se l'abbandono non riesce la risposta è ``503``. Un'esecuzione in corso da più
di ``govpay.batch.stale-threshold-minutes`` minuti senza aggiornamenti è
considerata bloccata e viene superata anche senza ``force``.

Stato:

.. code-block:: bash

   curl http://localhost:10001/api/batch/status

.. code-block:: json

   {
     "running": true,
     "executionId": 43,
     "clusterId": "172.18.0.7",
     "startTime": "2026-12-16T10:00:00.412",
     "runningSeconds": 95,
     "status": "STARTED",
     "currentStep": "ecSyncAcquisitionStep"
   }

Senza esecuzioni in corso la risposta è ``{"running": false}``.

Ultima esecuzione conclusa:

.. code-block:: bash

   curl http://localhost:10001/api/batch/lastExecution

.. code-block:: json

   {
     "executionId": 42,
     "clusterId": "172.18.0.7",
     "startTime": "2026-12-16T08:00:00.120",
     "endTime": "2026-12-16T08:03:12.640",
     "durationSeconds": 192,
     "status": "COMPLETED",
     "exitCode": "COMPLETED",
     "triggerType": "SCHEDULED"
   }

``triggerType`` vale ``SCHEDULED`` per gli avvii dello scheduler o del
profilo ``cron`` e ``MANUAL`` per quelli via REST; ``exitDescription``, se
presente, riporta il messaggio di errore, troncato a 500 caratteri.

Prossima esecuzione:

.. code-block:: bash

   curl http://localhost:10001/api/batch/nextExecution

.. code-block:: json

   {
     "schedulingMode": "scheduler",
     "nextExecutionTime": "2026-12-16T10:03:12.640",
     "intervalMillis": 7200000,
     "intervalFormatted": "2 ore",
     "lastCompletedTime": "2026-12-16T08:03:12.640"
   }

Le date sono data e ora locali, nel fuso orario del batch
(``spring.jackson.time-zone``).

Elenco delle esecuzioni, con i filtri facoltativi ``stato`` (uno o più stati
Spring Batch separati da virgola, per esempio ``COMPLETED,FAILED``),
``dataInizioMin`` e ``dataInizioMax`` (data e ora con fuso orario), ``page``
(da 1, default 1), ``limit`` (default 10) e ``total`` (``true`` per avere il
numero totale di risultati e di pagine):

.. code-block:: bash

   curl -G http://localhost:10001/api/batch/executions \
     --data-urlencode 'stato=FAILED' \
     --data-urlencode 'dataInizioMin=2026-12-01T00:00:00+01:00' \
     --data-urlencode 'total=true'

.. code-block:: json

   {
     "results": [
       {
         "executionId": 37,
         "status": "FAILED",
         "startTime": "2026-12-15T22:00:00.315",
         "endTime": "2026-12-15T22:00:41.002",
         "triggerType": "SCHEDULED"
       }
     ],
     "page": 1,
     "limit": 10,
     "hasNextPage": false,
     "totalResults": 1,
     "totalPages": 1
   }

Arresto di un'esecuzione e svuotamento della cache dei client verso pagoPA,
da usare dopo aver modificato il connettore di un intermediario:

.. code-block:: bash

   curl -i -X DELETE http://localhost:10001/api/batch/executions/43
   curl http://localhost:10001/api/batch/cache/clear

Report e notifica via mail
--------------------------

A ogni esecuzione il batch scrive in ``govpay.report.dir`` un report CSV per
ogni intermediario che ha almeno un IBAN su pagoPA:
``reportCheckIban-<codIntermediario>-<yyyyMMdd_HHmmss>.csv``, codifica UTF-8,
con una riga di intestazione e un record per IBAN. Gli intermediari senza IBAN
non producono file; i report non vengono cancellati dal batch.

.. list-table::
   :header-rows: 1
   :widths: 25 75

   * - Colonna
     - Contenuto
   * - ``codFiscale``
     - Codice fiscale dell'Ente Creditore titolare dell'IBAN.
   * - ``name``
     - Intestatario dell'IBAN su pagoPA.
   * - ``iban``
     - IBAN.
   * - ``status``
     - Stato dell'IBAN su pagoPA.
   * - ``validityDate``
     - Data di inizio validità su pagoPA.
   * - ``descrizione``, ``label``
     - Descrizione ed etichetta dell'IBAN su pagoPA.
   * - ``checkStato``
     - Esito del confronto con GovPay.
   * - ``checkMotivo``
     - Differenze riscontrate, per esempio
       ``Presenza di differenze: Descrizione,Intestatario``.

Con ``govpay.report.invia_mail=true`` i report sono inviati a
``govpay.report.destinatario``. La mail parte solo se:

- c'è almeno un destinatario;
- in GovPay il server di posta delle Impostazioni (Comunicazioni Mail) è
  configurato e abilitato;
- la verifica degli IBAN è terminata correttamente: con lo step fallito i
  report sarebbero parziali;
- c'è almeno un report con dati.

Altrimenti la mail non parte e il log ne riporta il motivo. Il testo contiene
il messaggio configurato e il numero di IBAN per esito, in totale e per
intermediario:

.. code-block:: text

   In allegato il report di verifica IBAN.

   Esito della verifica:
     OK: 12
     NON_CENSITO: 2
     INFO_DIVERSE: 1
     NON_ATTIVO: 0

   Dettaglio per intermediario:
     01234567890: OK 12, NON_CENSITO 2, INFO_DIVERSE 1

Elaborazione
------------

Il job crea una partizione per ogni intermediario con il connettore di
backoffice EC valorizzato e ne elabora fino a ``govpay.batch.thread-pool-size``
in parallelo. Gli step sono eseguiti in sequenza e il job si ferma al primo
step fallito: se la verifica degli IBAN fallisce, per esempio per un
disservizio di pagoPA, la cache non viene ripulita e la sincronizzazione degli
Enti Creditori non viene eseguita fino al ciclo successivo.

Verifica degli IBAN
~~~~~~~~~~~~~~~~~~~

Il batch legge da pagoPA tutte le pagine degli IBAN dell'intermediario
(``GET /brokers/{brokerCode}/ibans``) e cerca ogni IBAN tra quelli censiti in
GovPay per lo stesso dominio (tabella ``iban_accredito``):

.. list-table::
   :header-rows: 1
   :widths: 20 80

   * - Esito
     - Quando
   * - ``NON_CENSITO``
     - L'IBAN non è censito in GovPay per il dominio.
   * - ``OK``
     - Abilitazione, descrizione e intestatario coincidono e l'IBAN è attivo.
   * - ``INFO_DIVERSE``
     - Differiscono l'abilitazione, la descrizione o l'intestatario; i campi
       diversi sono elencati in ``checkMotivo``.
   * - ``NON_ATTIVO``
     - L'IBAN non è attivo né su pagoPA né in GovPay, e gli altri dati
       coincidono.

Su pagoPA un IBAN è considerato attivo se lo stato è ``ATTIVO`` e la data di
validità è raggiunta. Uno stato pagoPA non riconosciuto è trattato come non
attivo e segnalato nel log e in ``checkMotivo``.

L'esito è salvato in ``pagopa_iban_cache`` (chiave dominio e IBAN) e nel
report. Lo step successivo, ``cleanupStaleIbanCacheStep``, cancella le righe
non aggiornate dall'esecuzione corrente, cioè gli IBAN che pagoPA non ha più
restituito.

Sincronizzazione degli Enti Creditori
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Il batch legge gli Enti Creditori dell'intermediario
(``GET /brokers/{brokerCode}/creditor_institutions``) e li confronta per
codice fiscale con i domini di GovPay: esito ``NON_CENSITO`` se il dominio
manca, ``INFO_DIVERSE`` se differiscono ragione sociale, aux digit, segregation
code, CBILL o stazione, altrimenti ``OK``. L'esito è salvato in
``pagopa_ec_cache`` (chiave codice fiscale); ``cleanupStaleEntiCreditoriStep``
cancella gli Enti Creditori che pagoPA non ha più restituito.

Eventi sul Giornale degli Eventi
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Se il connettore del Giornale degli Eventi è abilitato in GovPay, le chiamate
a pagoPA producono un evento con componente ``API_PAGOPA``, categoria
``INTERFACCIA``, ruolo ``CLIENT`` e tipo ``getAllIbans`` o
``getBrokerInstitutions``, con l'esito della chiamata e il cluster-id del
nodo. Gli eventi sono inviati in modo asincrono: un GDE non raggiungibile
produce solo un avviso nel log. Gli eventi sono consultabili nel Giornale
degli Eventi della console (:ref:`utente_giornale`).

Metriche del batch e monitoraggio
---------------------------------

Con lo scheduler interno gli endpoint actuator rispondono sulla porta del
servizio, o su ``management.server.port`` se impostata:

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

Il job è nel tag ``job_name`` (``ibanCheckJob``). Tutte le metriche hanno il
tag ``nodo``, uguale al cluster-id, e ``application="govpay-iban-batch"``. Nel
container il cluster-id è l'indirizzo IP, quindi dopo un riavvio le serie
hanno un ``nodo`` nuovo: le query che non riguardano un nodo specifico vanno
aggregate, per esempio con ``sum without (nodo, instance)``. Tag, proprietà e
query PromQL per gli allarmi sono descritti nel
`README di govpay-common <https://github.com/link-it/govpay-common#metriche-di-esecuzione-dei-batch>`__.

Esempio di configurazione di Prometheus, con gli endpoint actuator sulla
porta dedicata ``9090``:

.. code-block:: yaml

   scrape_configs:
     - job_name: govpay-iban-batch
       metrics_path: /actuator/prometheus
       static_configs:
         - targets: ["iban-batch-nodo1:9090", "iban-batch-nodo2:9090"]

Con il profilo ``cron`` non c'è server HTTP e il processo termina a fine job:
le metriche non sono disponibili e l'esito si ricava dal codice di uscita, dai
log e dalle tabelle Spring Batch.

Esecuzione su più nodi
----------------------

Più istanze collegate allo stesso database si coordinano tramite i metadati
Spring Batch:

- prima di avviare il job, ogni nodo controlla se è già in esecuzione; se lo
  è su un altro nodo non lo avvia e registra il tentativo nella metrica
  ``govpay_batch_schedule_ticks_total`` con ``esito_tick="RUNNING_ON_OTHER_NODE"``;
- un'esecuzione senza aggiornamenti da più di
  ``govpay.batch.stale-threshold-minutes`` minuti, per esempio perché il nodo
  che la eseguiva si è fermato, è considerata bloccata: viene abbandonata e il
  job riavviato;
- le API ``status``, ``lastExecution`` ed ``executions`` mostrano anche le
  esecuzioni degli altri nodi, con il loro ``clusterId``.

Ogni nodo deve avere un cluster-id diverso
(:ref:`componenti_iban_dispiegamento`).
