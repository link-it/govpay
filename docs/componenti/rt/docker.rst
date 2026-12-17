.. _componenti_rt_docker:

Esecuzione con Docker
=====================

L'immagine è pubblicata su Docker Hub come
`linkitaly/govpay-rt-batch <https://hub.docker.com/r/linkitaly/govpay-rt-batch>`_
per le release e come ``linkitaly/govpay-rt-batch-dev`` per le versioni di
sviluppo, a ogni push sui rami di linea.

- **Porta:** ``10001``, con lo scheduler interno.
- **Driver JDBC:** non inclusi, si montano in ``/opt/jdbc-drivers``
  (:ref:`componenti_rt_dispiegamento`).
- **Log:** sullo standard output e in ``/var/log/govpay-rt/govpay-rt.log``.
- **Script SQL:** il contenuto di ``sql.zip`` è in ``/opt/sql``; lo script di
  svecchiamento dei metadati è ``/opt/sql/cleanup/spring-batch-cleanup.sh``.
- **Database supportati dall'immagine:** PostgreSQL, MySQL/MariaDB, Oracle e
  SQL Server.
- **Costruzione dell'immagine in locale:** dopo ``mvn clean install -Pjar,dist``,
  ``cd docker && ./build_image.sh -l ../target/govpay-rt-batch.jar -t <repository>:<tag>``;
  scansione delle vulnerabilità in
  `docker/SCANSIONE.md <https://github.com/link-it/govpay-rt-batch/blob/3.11.x/docker/SCANSIONE.md>`__.

Avvio con docker run
--------------------

.. code-block:: bash

   docker run -d --name govpay-rt-batch -p 10001:10001 \
     -v ./jdbc-drivers:/opt/jdbc-drivers:ro \
     -e GOVPAY_DB_TYPE=postgresql \
     -e GOVPAY_DB_SERVER=dbhost:5432 \
     -e GOVPAY_DB_NAME=govpay \
     -e GOVPAY_DB_USER=govpay \
     -e GOVPAY_DB_PASSWORD=<password> \
     -e GOVPAY_URL=http://core:8080/govpay-api-pagopa/internal/PagamentiTelematiciCCPservice \
     -e GOVPAY_AUTH_USERNAME=<utente> \
     -e GOVPAY_AUTH_PASSWORD=<password> \
     linkitaly/govpay-rt-batch:<versione>

All'avvio il container scrive nel log un riepilogo della configurazione
(modalità di esecuzione, porta, intervallo dello scheduler, database, pool,
cluster id); il servizio è pronto quando l'health check risponde ``UP``:

.. code-block:: bash

   docker logs govpay-rt-batch
   curl http://localhost:10001/actuator/health

Per creare le tabelle Spring Batch al primo avvio si aggiunge
``-e GOVPAY_RT_POP_DB_SKIP=FALSE``: l'entrypoint attende che la porta del
database risponda, verifica se la tabella ``batch_job_execution_context``
esiste e, se manca, esegue lo script del database.

Avvio con Docker Compose
------------------------

Frammento di servizio, che parte solo quando il database è pronto e il
Giornale degli Eventi risponde all'health check, così gli eventi delle prime
esecuzioni non vanno persi:

.. code-block:: yaml

   services:
     govpay-rt:
       image: linkitaly/govpay-rt-batch:${BATCH_RT_VERSION}
       depends_on:
         postgres:   {condition: service_healthy}
         govpay-gde: {condition: service_healthy}
       environment:
         GOVPAY_DB_TYPE: postgresql
         GOVPAY_DB_SERVER: postgres:5432
         GOVPAY_DB_NAME: govpay
         GOVPAY_DB_USER: govpay
         GOVPAY_DB_PASSWORD: ${GOVPAY_DB_PASSWORD}
         GOVPAY_URL: "http://core:8080/govpay-api-pagopa/internal/PagamentiTelematiciCCPservice"
         GOVPAY_AUTH_USERNAME: ${GOVPAY_BATCH_USER}
         GOVPAY_AUTH_PASSWORD: ${GOVPAY_BATCH_PASSWORD}
       volumes:
         - ./jdbc-drivers:/opt/jdbc-drivers:ro
         - ./logs:/var/log/govpay-rt
       healthcheck:
         test: ["CMD", "wget", "--quiet", "--tries=1", "--spider", "http://localhost:10001/actuator/health"]
         interval: 30s
         timeout: 10s
         retries: 3
         start_period: 1m
       restart: unless-stopped

Il servizio del GDE con il suo health check è descritto in
:ref:`componenti_gde_docker`. L'ambiente completo, con il core, il database e
tutti i componenti, è descritto in :ref:`inst_container`.

Esecuzione singola
------------------

Con ``GOVPAY_RT_BATCH_USA_CRON=true`` il container esegue ``rtRetrieveJob`` una
volta, senza server HTTP, e termina a fine job: la pianificazione è affidata
all'esterno, per esempio a un CronJob Kubernetes. In questa modalità non ci
sono health check, API REST né metriche
(:ref:`componenti_rt_esecuzione`).

.. code-block:: bash

   docker run --rm \
     -v ./jdbc-drivers:/opt/jdbc-drivers:ro \
     -e GOVPAY_RT_BATCH_USA_CRON=true \
     -e GOVPAY_DB_TYPE=postgresql \
     -e GOVPAY_DB_SERVER=dbhost:5432 \
     -e GOVPAY_DB_NAME=govpay \
     -e GOVPAY_DB_USER=govpay \
     -e GOVPAY_DB_PASSWORD=<password> \
     -e GOVPAY_URL=http://core:8080/govpay-api-pagopa/internal/PagamentiTelematiciCCPservice \
     -e GOVPAY_AUTH_USERNAME=<utente> \
     -e GOVPAY_AUTH_PASSWORD=<password> \
     linkitaly/govpay-rt-batch:<versione>

Variabili d'ambiente
--------------------

Oltre alle variabili seguenti si possono usare tutte le proprietà di
:ref:`componenti_rt_configurazione` in forma di variabile Spring Boot, per
esempio ``GOVPAY_URL``, ``GOVPAY_BATCH_FINESTRATEMPORALE=60`` o
``LOGGING_LEVEL_IT_GOVPAY=DEBUG``.

.. list-table::
   :header-rows: 1
   :widths: 35 12 18 35

   * - Variabile
     - Obbligatoria
     - Default
     - Descrizione
   * - ``GOVPAY_DB_TYPE``
     - sì
     - \-
     - Tipo di database: ``postgresql``, ``mysql``, ``mariadb``, ``oracle``,
       ``sqlserver``.
   * - ``GOVPAY_DB_SERVER``
     - sì
     - \-
     - Server del database, ``host`` o ``host:porta``; senza porta si usa
       quella di default del database.
   * - ``GOVPAY_DB_NAME``
     - sì
     - \-
     - Nome del database; per Oracle service name o SID.
   * - ``GOVPAY_DB_USER``
     - sì
     - \-
     - Utente del database.
   * - ``GOVPAY_DB_PASSWORD``
     - sì
     - \-
     - Password del database; se manca l'avvio prosegue con un avviso.
   * - ``GOVPAY_DS_CONN_PARAM``
     - no
     - \-
     - Parametri aggiunti all'URL JDBC, per esempio
       ``zeroDateTimeBehavior=convertToNull`` per MySQL.
   * - ``GOVPAY_DS_JDBC_LIBS``
     - no
     - ``/opt/jdbc-drivers``
     - Directory dei driver JDBC.
   * - ``GOVPAY_ORACLE_JDBC_URL_TYPE``
     - no
     - ``servicename``
     - Formato dell'URL Oracle: ``servicename`` o ``sid``.
   * - ``ORACLE_TNS_ADMIN``
     - no
     - \-
     - Directory dei file TNS di Oracle.
   * - ``GOVPAY_RT_MIN_POOL``
     - no
     - ``2``
     - Connessioni minime inattive del pool.
   * - ``GOVPAY_RT_MAX_POOL``
     - no
     - ``10``
     - Connessioni massime del pool.
   * - ``GOVPAY_RT_BATCH_USA_CRON``
     - no
     - \-
     - ``true``, ``si``, ``yes`` o ``1``: esecuzione singola con il profilo
       ``cron``, senza server HTTP. Altrimenti scheduler interno.
   * - ``GOVPAY_RT_BATCH_INTERVALLO_CRON``
     - no
     - ``120``
     - Minuti tra un'esecuzione e l'altra con lo scheduler interno (intero
       maggiore di zero); l'entrypoint li converte in
       ``SCHEDULER_RTRETRIEVEJOB_FIXEDDELAYSTRING``.
   * - ``SCHEDULER_RTRETRIEVEJOB_FIXEDDELAYSTRING``
     - no
     - \-
     - Intervallo dello scheduler interno in ms; se impostata ha la precedenza
       su ``GOVPAY_RT_BATCH_INTERVALLO_CRON``, che viene ignorata.
   * - ``SERVER_PORT``
     - no
     - ``10001``
     - Porta HTTP con lo scheduler interno.
   * - ``MANAGEMENT_SERVER_PORT``
     - no
     - porta del servizio
     - Porta dedicata agli endpoint actuator.
   * - ``MANAGEMENT_ENDPOINTS``
     - no
     - ``health,info,metrics,prometheus``
     - Endpoint actuator esposti.
   * - ``LOG_LEVEL_REFRESH_INTERVAL``
     - no
     - ``60s``
     - Intervallo di rilettura dei livelli di log dal database.
   * - ``GOVPAY_RT_POP_DB_SKIP``
     - no
     - ``TRUE``
     - ``FALSE`` crea all'avvio le tabelle Spring Batch, se la tabella
       ``GOVPAY_RT_DB_CHECK_TABLE`` non esiste.
   * - ``GOVPAY_RT_DB_CHECK_TABLE``
     - no
     - ``batch_job_execution_context``
     - Tabella che indica che lo schema Spring Batch è già presente.
   * - ``GOVPAY_RT_LIVE_DB_CHECK_SKIP``
     - no
     - ``FALSE``
     - Salta l'attesa della porta del database prima dell'inizializzazione.
   * - ``GOVPAY_RT_LIVE_DB_CHECK_MAX_RETRY``
     - no
     - ``30``
     - Tentativi di connessione alla porta del database.
   * - ``GOVPAY_RT_LIVE_DB_CHECK_SLEEP_TIME``
     - no
     - ``2``
     - Secondi tra un tentativo e l'altro.
   * - ``GOVPAY_RT_LIVE_DB_CHECK_CONNECT_TIMEOUT``
     - no
     - ``5``
     - Timeout di ogni tentativo di connessione, in secondi.
   * - ``GOVPAY_RT_READY_DB_CHECK_SKIP``
     - no
     - ``FALSE``
     - Salta la verifica della tabella e crea comunque lo schema.
   * - ``GOVPAY_RT_READY_DB_CHECK_MAX_RETRY``
     - no
     - ``5``
     - Tentativi della verifica della tabella.
   * - ``GOVPAY_RT_READY_DB_CHECK_SLEEP_TIME``
     - no
     - ``2``
     - Secondi tra un tentativo e l'altro.
   * - ``GOVPAY_RT_JVM_MAX_RAM_PERCENTAGE``
     - no
     - ``80``
     - ``-XX:MaxRAMPercentage`` della JVM.
   * - ``GOVPAY_RT_JVM_INITIAL_RAM_PERCENTAGE``
     - no
     - \-
     - ``-XX:InitialRAMPercentage`` della JVM.
   * - ``GOVPAY_RT_JVM_MIN_RAM_PERCENTAGE``
     - no
     - \-
     - ``-XX:MinRAMPercentage`` della JVM.
   * - ``GOVPAY_RT_JVM_MAX_METASPACE_SIZE``
     - no
     - \-
     - ``-XX:MaxMetaspaceSize`` della JVM.
   * - ``GOVPAY_RT_JVM_MAX_DIRECT_MEMORY_SIZE``
     - no
     - \-
     - ``-XX:MaxDirectMemorySize`` della JVM.
   * - ``JAVA_OPTS``
     - no
     - \-
     - Opzioni aggiuntive della JVM.

Le variabili ``GOVPAY_RT_LIVE_DB_CHECK_*`` e ``GOVPAY_RT_READY_DB_CHECK_*``
valgono solo con ``GOVPAY_RT_POP_DB_SKIP=FALSE``. L'identificativo del nodo
(``govpay.batch.cluster-id``) è impostato dall'entrypoint, con la variabile
``GOVPAY_BATCH_CLUSTER_ID``, all'indirizzo IP del container o al suo hostname
se l'IP non si ricava: un valore passato dall'esterno viene sovrascritto. Le
altre variabili che compaiono negli script dell'immagine (per esempio
``INTERVALLO_MINUTI``, ``HSQLDB_SHA256``) sono interne e non vanno impostate.

Esempio per Oracle con SID:

.. code-block:: bash

   docker run -d --name govpay-rt-batch -p 10001:10001 \
     -v ./jdbc-drivers:/opt/jdbc-drivers:ro \
     -e GOVPAY_DB_TYPE=oracle \
     -e GOVPAY_DB_SERVER=dbhost:1521 \
     -e GOVPAY_DB_NAME=GOVPAY \
     -e GOVPAY_ORACLE_JDBC_URL_TYPE=sid \
     -e GOVPAY_DB_USER=govpay \
     -e GOVPAY_DB_PASSWORD=<password> \
     -e GOVPAY_URL=http://core:8080/govpay-api-pagopa/internal/PagamentiTelematiciCCPservice \
     -e GOVPAY_AUTH_USERNAME=<utente> \
     -e GOVPAY_AUTH_PASSWORD=<password> \
     linkitaly/govpay-rt-batch:<versione>

.. warning::

   L'API REST e gli endpoint actuator non applicano autenticazione: pubblicare
   la porta ``10001`` solo sulla rete interna dei componenti GovPay. In Docker
   Compose è sufficiente non dichiarare ``ports`` e lasciare il servizio sulla
   rete interna del progetto.
