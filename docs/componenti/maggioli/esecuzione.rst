.. _componenti_maggioli_esecuzione:

Esecuzione ed elaborazione
==========================

Gli esempi usano un batch in ascolto su ``http://localhost:10001`` (container);
con il jar la porta è quella di ``server.port`` (``10007`` negli esempi di
:ref:`componenti_maggioli_dispiegamento`), con il war la base è
``http://<host>:<porta>/govpay-maggioli-jppa``. I dati negli esempi sono
fittizi.

Modalità di esecuzione
----------------------

.. list-table::
   :header-rows: 1
   :widths: 20 30 50

   * - Modalità
     - Come si attiva
     - Comportamento
   * - Scheduler interno
     - default (nessun profilo); è l'unica modalità del war
     - Il processo resta attivo ed esegue il job ogni
       ``scheduler.maggioliJppaNotificationJob.fixedDelayString`` ms, contati
       dalla fine dell'esecuzione precedente: 10 minuti con il jar, 120 minuti
       nel container (``GOVPAY_MAGGIOLI_JPPA_BATCH_INTERVALLO_CRON``). La prima
       esecuzione parte subito dopo l'avvio. Espone l'API REST e gli endpoint
       actuator. Con ``govpay.batch.enabled=false`` lo scheduler non avvia il
       job e resta solo l'avvio via REST.
   * - Esecuzione singola
     - ``--spring.profiles.active=cron``; nel container
       ``GOVPAY_MAGGIOLI_JPPA_BATCH_USA_CRON=true``
     - Esegue il job una volta e termina: la pianificazione è affidata a un
       cron esterno.

Esecuzione singola con il jar:

.. code-block:: bash

   java -Dloader.path=./jdbc-drivers \
        -Dspring.datasource.url=jdbc:postgresql://localhost:5432/govpay \
        -Dspring.datasource.username=govpay \
        -Dspring.datasource.password=<password> \
        -Dspring.main.web-application-type=none \
        -jar govpay-maggioli-jppa-batch-<versione>.jar --spring.profiles.active=cron

Senza ``-Dspring.main.web-application-type=none`` il server HTTP parte comunque,
sulla porta ``server.port``. Codici di uscita:

.. list-table::
   :header-rows: 1
   :widths: 15 85

   * - Codice
     - Quando
   * - ``0``
     - Il job è terminato con stato ``COMPLETED``, oppure risulta già in
       esecuzione su questo o su un altro nodo e non è stato avviato.
   * - ``1``
     - Il job è terminato con un altro stato (per esempio ``FAILED``), non è
       stato possibile avviarlo oppure superare un'esecuzione bloccata.

Il dettaglio dell'esito va letto nei log.

Avvio manuale via REST
----------------------

Con lo scheduler interno il batch espone, sotto ``/api/batch``, l'API comune
ai batch GovPay. È la stessa API che GovPay chiama tramite la Base URL
``it.govpay.batch.maggioli.endpoint.url`` (operazione
``inviaNotificheMaggioli``).

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - Metodo e path
     - Descrizione
   * - ``GET /api/batch/run``
     - Avvia il job in modo asincrono: ``202``, oppure ``409`` se è già in
       avvio o in esecuzione.
   * - ``GET /api/batch/run?force=true``
     - Avvia il job anche se risulta un'esecuzione in corso, che viene
       abbandonata.
   * - ``GET /api/batch/status``
     - Stato corrente del job.
   * - ``GET /api/batch/lastExecution``
     - Ultima esecuzione completata.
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
     - Svuota la cache dei connettori.

.. warning::

   L'API non applica autenticazione: va esposta solo sulla rete interna dei
   componenti GovPay.

Avvio
~~~~~

.. code-block:: bash

   curl -i -H 'X-Correlation-ID: esempio-doc-001' http://localhost:10001/api/batch/run

Il batch risponde ``202`` senza corpo e avvia il job in background. Il
correlation id della richiesta, letto dall'header ``X-Correlation-ID`` o
``X-Request-ID``, compare in tutte le righe di log dell'esecuzione.

Se il job è già in esecuzione la risposta è ``409``, in formato
``application/problem+json``:

.. code-block:: json

   {
     "title": "Conflitto",
     "status": 409,
     "detail": "Il job maggioliJppaNotificationJob è già in esecuzione (JobExecution ID: 42, Cluster: 172.18.0.9). Usa il parametro force=true per terminarlo forzatamente."
   }

Se l'esecuzione in corso risulta bloccata da più di
``govpay.batch.stale-threshold-minutes`` minuti, viene abbandonata e il job
riparte senza bisogno di ``force``.

Stato
~~~~~

.. code-block:: bash

   curl http://localhost:10001/api/batch/status

Senza esecuzioni in corso:

.. code-block:: json

   { "running": false }

Durante un'esecuzione:

.. code-block:: json

   {
     "running": true,
     "executionId": 43,
     "clusterId": "172.18.0.9",
     "startTime": "2026-12-16T10:00:00.412",
     "runningSeconds": 37,
     "status": "STARTED",
     "currentStep": "maggioliHeadersAcquisitionStep"
   }

Ultima e prossima esecuzione
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   curl http://localhost:10001/api/batch/lastExecution

.. code-block:: json

   {
     "executionId": 43,
     "clusterId": "172.18.0.9",
     "startTime": "2026-12-16T10:00:00.412",
     "endTime": "2026-12-16T10:01:12.087",
     "durationSeconds": 71,
     "status": "COMPLETED",
     "exitCode": "COMPLETED",
     "triggerType": "MANUAL"
   }

``triggerType`` vale ``MANUAL`` per gli avvii via REST e ``SCHEDULED`` per
quelli dello scheduler o del profilo ``cron``; in caso di errore
``exitDescription`` riporta il messaggio, troncato a 500 caratteri. Senza
esecuzioni completate la risposta è ``{}``.

.. code-block:: bash

   curl http://localhost:10001/api/batch/nextExecution

.. code-block:: json

   {
     "schedulingMode": "scheduler",
     "nextExecutionTime": "2026-12-16T12:01:12.087",
     "intervalMillis": 7200000,
     "intervalFormatted": "2 ore",
     "lastCompletedTime": "2026-12-16T10:01:12.087"
   }

Storico delle esecuzioni
~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   # esecuzioni fallite, con il totale
   curl 'http://localhost:10001/api/batch/executions?stato=FAILED&total=true'

   # esecuzioni avviate in una finestra temporale
   curl -G http://localhost:10001/api/batch/executions \
     --data-urlencode 'dataInizioMin=2026-12-16T00:00:00+01:00' \
     --data-urlencode 'dataInizioMax=2026-12-16T23:59:59+01:00'

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Parametro
     - Significato
   * - ``stato``
     - Stato Spring Batch (``COMPLETED``, ``FAILED``, ``STOPPED``,
       ``ABANDONED``, ...), anche più valori separati da virgola.
   * - ``dataInizioMin``, ``dataInizioMax``
     - Finestra sulla data di avvio; data e ora con fuso orario.
   * - ``page``, ``limit``
     - Pagina (da 1) ed elementi per pagina (default 10).
   * - ``total``
     - Con ``true`` calcola anche ``totalResults`` e ``totalPages``.

.. code-block:: json

   {
     "results": [
       {
         "executionId": 43,
         "status": "COMPLETED",
         "startTime": "2026-12-16T10:00:00.412",
         "endTime": "2026-12-16T10:01:12.087",
         "triggerType": "MANUAL"
       }
     ],
     "page": 1,
     "limit": 10,
     "hasNextPage": false
   }

``GET /api/batch/executions/{executionId}`` restituisce lo stesso dettaglio di
``lastExecution`` per un'esecuzione qualsiasi, ``404`` se non esiste.
``DELETE /api/batch/executions/{executionId}`` chiede l'arresto
dell'esecuzione e risponde ``202``, oppure ``409`` se non è in corso.

Elaborazione
------------

Il job ``maggioliJppaNotificationJob`` ha tre step:

1. **cleanupStep**: svuota ``jppa_notifiche``.
2. **maggioliHeadersAcquisitionStep**, con ``govpay.batch.thread-pool-size``
   domini in parallelo:

   - legge da ``jppa_config`` i domini abilitati;
   - per ogni dominio cerca in ``rpt`` le ricevute con
     ``cod_esito_pagamento`` ``0`` (eseguito) o ``2`` (parzialmente eseguito)
     e ``data_msg_ricevuta`` successiva a ``jppa_config.data_ultima_rt``;
   - inserisce gli id delle ricevute in ``jppa_notifiche``.

3. **maggioliSendNotificationStep**, partizionato per dominio; i domini senza
   connettore sono saltati con un avviso. Per ogni dominio:

   - legge le ricevute del dominio presenti in ``jppa_notifiche``, con
     pendenza e voci, in ordine di ``data_msg_ricevuta``;
   - per ogni ricevuta esegue il login e la notifica descritti in
     :ref:`componenti_maggioli`;
   - se il connettore prevede il tracciato di esito, scrive una riga del CSV
     per ricevuta;
   - a fine dominio aggiorna ``jppa_config.data_ultima_rt`` con la data
     dell'ultima ricevuta elaborata, chiude lo ZIP e spedisce l'email.

.. warning::

   Se ``data_ultima_rt`` è vuota il batch prende tutte le ricevute del
   dominio: alla prima esecuzione su un dominio notifica l'intero storico.
   Per partire da una certa data, impostarla nel connettore prima di
   abilitarlo.

Errori
~~~~~~

.. list-table::
   :header-rows: 1
   :widths: 35 65

   * - Caso
     - Comportamento
   * - Notifica con risposta HTTP 400
     - Non viene ritentata: la ricevuta finisce nel tracciato con esito
       ``ERRORE_INVIO`` e l'elaborazione prosegue.
   * - Notifica con altro errore HTTP o di rete
     - Ritentata fino a ``govpay.batch.max-retries`` volte, con attesa
       crescente da 2 a 10 secondi; poi fa fallire la partizione del dominio.
   * - Login fallito (errore o risposta senza token)
     - Fa fallire subito la partizione del dominio, senza nuovi tentativi.
   * - Esito negativo restituito da Maggioli
     - La ricevuta finisce nel tracciato con l'esito, gli avvisi e gli errori
       ricevuti.
   * - GDE non raggiungibile
     - L'evento è perso con un avviso nel log; il batch prosegue.

Una ricevuta elaborata, anche con esito ``ERRORE_INVIO`` o con un esito
negativo restituito da Maggioli, non viene più riproposta: ``data_ultima_rt``
avanza comunque. Per rinviarla va riportata indietro la data dell'ultima RT del
dominio, dal connettore in console.

Tracciato di esito
~~~~~~~~~~~~~~~~~~

Con ``INVIA_TRACCIATO_ESITO`` attivo nel connettore, per ogni dominio il batch
scrive in ``FILE_SYSTEM_PATH`` uno ZIP ``GOVPAY_<dominio>_<data>_<n>.zip`` con un
CSV. Le colonne sono:

.. code-block:: text

   idDominio,iuv,cpp,esito,warnings,errors

L'email va al primo indirizzo di ``EMAIL_INDIRIZZO``, con gli altri in copia, e
riporta l'ente creditore, la data dell'ultima ricevuta e il numero di
pagamenti; lo ZIP è allegato solo con ``EMAIL_ALLEGATO`` attivo. Il file resta
in ``FILE_SYSTEM_PATH``: la directory va ripulita periodicamente.

Monitoraggio
------------

Con lo scheduler interno gli endpoint actuator rispondono sulla porta del
servizio, o su ``management.server.port`` se impostata:

.. code-block:: bash

   curl http://localhost:10001/actuator/health       # stato, compresa la connessione al database
   curl http://localhost:10001/actuator/prometheus   # metriche in formato Prometheus

Per verificare l'attività del batch:

- l'API REST (``status``, ``lastExecution``, ``executions``) mostra esito e
  durata delle esecuzioni;
- il Giornale degli Eventi della console (:ref:`utente_giornale`) mostra login
  e notifiche, con il componente API Maggioli JPPA, le operazioni
  ``loginUsingPOST`` e ``postPagamentiV2UsingPOST`` e i messaggi scambiati;
- il log riporta, per ogni dominio, le ricevute trovate e l'esito di ogni
  notifica.

Con il profilo ``cron`` e senza server HTTP l'esito si ricava dai log e dal
codice di uscita.
