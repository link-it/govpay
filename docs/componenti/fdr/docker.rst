.. _componenti_fdr_docker:

Esecuzione con Docker
=====================

L'immagine è pubblicata su Docker Hub come
`linkitaly/govpay-fdr-batch <https://hub.docker.com/r/linkitaly/govpay-fdr-batch>`_
per le release e come ``linkitaly/govpay-fdr-batch-dev`` per le versioni di
sviluppo, a ogni push sui rami di linea.

- **Porta:** ``10001``, con lo scheduler interno; nella modalità ``cron`` non
  c'è server HTTP.
- **Driver JDBC:** non inclusi, si montano in ``/opt/jdbc-drivers``
  (:ref:`componenti_fdr_dispiegamento`).
- **Log:** sullo standard output e in ``/var/log/govpay-fdr/govpay-fdr.log``.
- **Utente:** il processo gira con l'utente ``govpay`` del container.
- **Database supportati dall'immagine:** PostgreSQL, MySQL/MariaDB, Oracle e
  SQL Server.
- **Costruzione dell'immagine in locale:** `docker/DOCKER.md <https://github.com/link-it/govpay-fdr-batch/blob/3.11.x/docker/DOCKER.md>`__.

Avvio con docker run
--------------------

.. code-block:: bash

   docker run -d --name govpay-fdr -p 10001:10001 \
     -v ./jdbc-drivers:/opt/jdbc-drivers:ro \
     -e GOVPAY_DB_TYPE=postgresql \
     -e GOVPAY_DB_SERVER=dbhost:5432 \
     -e GOVPAY_DB_NAME=govpay \
     -e GOVPAY_DB_USER=govpay \
     -e GOVPAY_DB_PASSWORD=<password> \
     linkitaly/govpay-fdr-batch:<versione>

All'avvio il container scrive nel log un riepilogo della configurazione
(database, pool, cluster ID, modalità di esecuzione); il servizio è pronto
quando l'health check risponde ``UP``:

.. code-block:: bash

   docker logs govpay-fdr
   curl http://localhost:10001/actuator/health

Con lo scheduler interno il job parte subito dopo l'avvio e poi ogni
``GOVPAY_FDR_BATCH_INTERVALLO_CRON`` minuti.

Per l'acquisizione da file system si monta la directory dei flussi e si
impostano ``GOVPAY_FDR_INPUT_ENABLED=true`` e ``GOVPAY_FDR_INPUT_DIR``.
L'utente ``govpay`` del container deve poter scrivere nella directory montata,
perché il batch rinomina i file presi in carico e crea ``processed`` ed
``error``:

.. code-block:: bash

   docker run -d --name govpay-fdr -p 10001:10001 \
     -v ./jdbc-drivers:/opt/jdbc-drivers:ro \
     -v ./fdr-input:/var/govpay/fdr/input \
     -e GOVPAY_FDR_INPUT_ENABLED=true \
     -e GOVPAY_FDR_INPUT_DIR=/var/govpay/fdr/input \
     -e GOVPAY_DB_TYPE=postgresql \
     -e GOVPAY_DB_SERVER=dbhost:5432 \
     -e GOVPAY_DB_NAME=govpay \
     -e GOVPAY_DB_USER=govpay \
     -e GOVPAY_DB_PASSWORD=<password> \
     linkitaly/govpay-fdr-batch:<versione>

Avvio con Docker Compose
------------------------

Frammento di servizio, con lo scheduler interno. ``depends_on`` fa partire il
batch solo quando il database e il Giornale degli Eventi rispondono, così gli
eventi della prima esecuzione non vanno persi (:ref:`componenti_gde_docker`):

.. code-block:: yaml

   services:
     govpay-fdr:
       image: linkitaly/govpay-fdr-batch:${BATCH_FDR_VERSION}
       depends_on:
         postgres:   {condition: service_healthy}
         govpay-gde: {condition: service_healthy}
       environment:
         GOVPAY_DB_TYPE: postgresql
         GOVPAY_DB_SERVER: postgres:5432
         GOVPAY_DB_NAME: govpay
         GOVPAY_DB_USER: govpay
         GOVPAY_DB_PASSWORD: ${GOVPAY_DB_PASSWORD}
       volumes:
         - ./jdbc-drivers:/opt/jdbc-drivers:ro
         - ./logs:/var/log/govpay-fdr
       healthcheck:
         test: ["CMD", "wget", "--quiet", "--tries=1", "--spider", "http://localhost:10001/actuator/health"]
         interval: 30s
         timeout: 10s
         retries: 3
         start_period: 1m
       restart: unless-stopped

Nella stessa rete del progetto il core raggiunge il batch con la Base URL
``http://govpay-fdr:10001/api/batch``, da indicare in GovPay al posto di quella
proposta dall'installer (:ref:`componenti_fdr`).

L'ambiente completo, con il core, il database e tutti i componenti, è
descritto in :ref:`inst_container`.

Esecuzione singola (modalità cron)
----------------------------------

Con ``GOVPAY_FDR_BATCH_USA_CRON=true`` il container esegue il job una volta,
senza server HTTP, e termina: la pianificazione è esterna, per esempio un cron
di sistema o un CronJob Kubernetes. In questa modalità non si usano
``healthcheck`` né ``restart: unless-stopped``, che riavvierebbe il container
subito dopo ogni esecuzione:

.. code-block:: bash

   docker run --rm --name govpay-fdr-cron \
     -v ./jdbc-drivers:/opt/jdbc-drivers:ro \
     -e GOVPAY_FDR_BATCH_USA_CRON=true \
     -e GOVPAY_DB_TYPE=postgresql \
     -e GOVPAY_DB_SERVER=dbhost:5432 \
     -e GOVPAY_DB_NAME=govpay \
     -e GOVPAY_DB_USER=govpay \
     -e GOVPAY_DB_PASSWORD=<password> \
     linkitaly/govpay-fdr-batch:<versione>

Il codice di uscita del container è quello del processo
(:ref:`componenti_fdr_esecuzione`).

Variabili d'ambiente
--------------------

Oltre alle variabili seguenti si possono usare tutte le proprietà di
:ref:`componenti_fdr_configurazione` in forma di variabile Spring Boot, per
esempio ``GOVPAY_BATCH_THREAD_POOL_SIZE=10`` o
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
       ``zeroDateTimeBehavior=convertToNull`` per MySQL. Con SQL Server sono
       separati da ``;``, per esempio
       ``encrypt=true;trustServerCertificate=true`` per un certificato
       self-signed.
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
   * - ``GOVPAY_FDR_MIN_POOL``
     - no
     - ``2``
     - Connessioni minime inattive del pool.
   * - ``GOVPAY_FDR_MAX_POOL``
     - no
     - ``10``
     - Connessioni massime del pool.
   * - ``GOVPAY_FDR_BATCH_USA_CRON``
     - no
     - \-
     - ``true``, ``si``, ``yes`` o ``1``, senza distinzione fra maiuscole e
       minuscole: esecuzione singola con il profilo ``cron``. Altrimenti
       scheduler interno.
   * - ``GOVPAY_FDR_BATCH_INTERVALLO_CRON``
     - no
     - ``120``
     - Minuti tra un'esecuzione e l'altra con lo scheduler interno, intero
       maggiore di zero; l'entrypoint la converte in
       ``SCHEDULER_FDRACQUISITIONJOB_FIXEDDELAYSTRING``. Un valore non valido
       blocca l'avvio.
   * - ``SCHEDULER_FDRACQUISITIONJOB_FIXEDDELAYSTRING``
     - no
     - \-
     - Intervallo in millisecondi; se impostata ha la precedenza su
       ``GOVPAY_FDR_BATCH_INTERVALLO_CRON``.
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
   * - ``GOVPAY_FDR_POP_DB_SKIP``
     - no
     - ``TRUE``
     - ``FALSE`` crea all'avvio le tabelle Spring Batch, se manca la tabella
       ``GOVPAY_FDR_DB_CHECK_TABLE``, e la tabella ``fr_temp``, se manca.
   * - ``GOVPAY_FDR_DB_CHECK_TABLE``
     - no
     - ``batch_job_execution_context``
     - Tabella che indica che lo schema Spring Batch è già presente.
   * - ``GOVPAY_FDR_LIVE_DB_CHECK_SKIP``
     - no
     - ``FALSE``
     - Salta l'attesa della porta del database prima dell'inizializzazione.
   * - ``GOVPAY_FDR_LIVE_DB_CHECK_MAX_RETRY``
     - no
     - ``30``
     - Tentativi di connessione alla porta del database.
   * - ``GOVPAY_FDR_LIVE_DB_CHECK_SLEEP_TIME``
     - no
     - ``2``
     - Secondi tra un tentativo e l'altro.
   * - ``GOVPAY_FDR_LIVE_DB_CHECK_CONNECT_TIMEOUT``
     - no
     - ``5``
     - Timeout di ogni tentativo di connessione, in secondi.
   * - ``GOVPAY_FDR_READY_DB_CHECK_SKIP``
     - no
     - ``FALSE``
     - Salta la verifica delle tabelle e le crea comunque.
   * - ``GOVPAY_FDR_READY_DB_CHECK_MAX_RETRY``
     - no
     - ``5``
     - Tentativi della verifica delle tabelle.
   * - ``GOVPAY_FDR_READY_DB_CHECK_SLEEP_TIME``
     - no
     - ``2``
     - Secondi tra un tentativo e l'altro.
   * - ``GOVPAY_FDR_JVM_MAX_RAM_PERCENTAGE``
     - no
     - ``80``
     - ``-XX:MaxRAMPercentage`` della JVM.
   * - ``GOVPAY_FDR_JVM_INITIAL_RAM_PERCENTAGE``
     - no
     - \-
     - ``-XX:InitialRAMPercentage`` della JVM.
   * - ``GOVPAY_FDR_JVM_MIN_RAM_PERCENTAGE``
     - no
     - \-
     - ``-XX:MinRAMPercentage`` della JVM.
   * - ``GOVPAY_FDR_JVM_MAX_METASPACE_SIZE``
     - no
     - \-
     - ``-XX:MaxMetaspaceSize`` della JVM.
   * - ``GOVPAY_FDR_JVM_MAX_DIRECT_MEMORY_SIZE``
     - no
     - \-
     - ``-XX:MaxDirectMemorySize`` della JVM.
   * - ``JAVA_OPTS``
     - no
     - \-
     - Opzioni aggiuntive della JVM.

Le variabili ``GOVPAY_FDR_*_DB_CHECK_*`` e ``GOVPAY_FDR_DB_CHECK_TABLE`` hanno
effetto solo con ``GOVPAY_FDR_POP_DB_SKIP=FALSE``.

L'immagine imposta anche, con i valori di default del batch,
``SPRING_BATCH_JOB_ENABLED``, ``GOVPAY_BATCH_ENABLED``,
``GOVPAY_BATCH_MAX_RETRIES``, ``GOVPAY_BATCH_PAGE_SIZE``,
``GOVPAY_BATCH_THREAD_POOL_SIZE``, ``GOVPAY_BATCH_HEADERS_CHUNK_SIZE``,
``GOVPAY_BATCH_METADATA_CHUNK_SIZE``, ``GOVPAY_BATCH_PAYMENTS_CHUNK_SIZE``,
``GOVPAY_BATCH_SKIP_LIMIT``, ``GOVPAY_BATCH_STALE_THRESHOLD_MINUTES``,
``MANAGEMENT_ENDPOINTS_WEB_BASE_PATH``, i parametri del pool
``SPRING_DATASOURCE_HIKARI_*`` e ``LOGGING_FILE_NAME``: si possono
sovrascrivere con ``-e``.

L'identificativo del nodo (``govpay.batch.cluster-id``) è impostato
dall'entrypoint, con la variabile ``GOVPAY_BATCH_CLUSTER_ID``, all'indirizzo IP
del container, o al suo hostname se l'IP non si ricava: un valore passato
dall'esterno viene sovrascritto. Le altre variabili che compaiono negli script
dell'immagine, per esempio ``INTERVALLO_MINUTI`` e ``HSQLDB_SHA256``, sono
interne e non vanno impostate.

Esempio per SQL Server con certificato self-signed e creazione delle tabelle
all'avvio:

.. code-block:: bash

   docker run -d --name govpay-fdr -p 10001:10001 \
     -v ./jdbc-drivers:/opt/jdbc-drivers:ro \
     -e GOVPAY_DB_TYPE=sqlserver \
     -e GOVPAY_DB_SERVER=dbhost:1433 \
     -e GOVPAY_DB_NAME=govpay \
     -e GOVPAY_DS_CONN_PARAM='encrypt=true;trustServerCertificate=true' \
     -e GOVPAY_DB_USER=govpay \
     -e GOVPAY_DB_PASSWORD=<password> \
     -e GOVPAY_FDR_POP_DB_SKIP=FALSE \
     linkitaly/govpay-fdr-batch:<versione>

.. warning::

   L'API REST e gli endpoint actuator non applicano autenticazione: pubblicare
   la porta ``10001`` solo sulla rete interna dei componenti GovPay. In Docker
   Compose è sufficiente non dichiarare ``ports`` e lasciare il servizio sulla
   rete interna del progetto, da cui il core lo raggiunge.
