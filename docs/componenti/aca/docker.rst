.. _componenti_aca_docker:

Esecuzione con Docker
=====================

L'immagine è pubblicata su Docker Hub come
`linkitaly/govpay-aca-batch <https://hub.docker.com/r/linkitaly/govpay-aca-batch>`_
per le release e come ``linkitaly/govpay-aca-batch-dev`` per le versioni di
sviluppo, a ogni push sui rami di linea.

- **Porta:** ``10001``, con lo scheduler interno.
- **Driver JDBC:** non inclusi, si montano in ``/opt/jdbc-drivers``
  (:ref:`componenti_aca_dispiegamento`).
- **Log:** sullo standard output e in ``/var/log/govpay-aca/govpay-aca.log``.
- **Script SQL:** il contenuto di ``sql.zip`` in ``/opt/sql``.
- **Database supportati dall'immagine:** PostgreSQL, MySQL/MariaDB, Oracle e
  SQL Server.
- **Utente:** il container gira con l'utente non privilegiato ``govpay``.
- **Costruzione dell'immagine in locale:** `docker/DOCKER.md <https://github.com/link-it/govpay-aca-batch/blob/3.10.x/docker/DOCKER.md>`__.

Modalità di esecuzione
----------------------

La modalità dipende da ``GOVPAY_ACA_BATCH_USA_CRON``:

- **non impostata** (default): il container resta attivo con lo scheduler
  interno, esegue il job ogni ``GOVPAY_ACA_BATCH_INTERVALLO_CRON`` minuti (5
  per default) e risponde sulla porta ``10001`` con l'API REST e gli endpoint
  actuator;
- ``true``, ``si``, ``yes`` o ``1``: esegue il job una volta e termina
  (profilo ``cron``, senza server HTTP), da pianificare con un cron esterno o
  un CronJob Kubernetes.

.. note::

   Nelle immagini precedenti il significato era invertito: non impostata
   voleva dire esecuzione singola. Chi usa l'esecuzione singola deve ora
   impostare ``GOVPAY_ACA_BATCH_USA_CRON=true``; chi impostava ``true`` per lo
   scheduler interno deve toglierla.

Avvio con docker run
--------------------

Scheduler interno:

.. code-block:: bash

   docker run -d --name govpay-aca -p 10001:10001 \
     -v ./jdbc-drivers:/opt/jdbc-drivers:ro \
     -e GOVPAY_DB_TYPE=postgresql \
     -e GOVPAY_DB_SERVER=dbhost:5432 \
     -e GOVPAY_DB_NAME=govpay \
     -e GOVPAY_DB_USER=govpay \
     -e GOVPAY_DB_PASSWORD=<password> \
     -e GOVPAY_ACA_BATCH_INTERVALLO_CRON=10 \
     linkitaly/govpay-aca-batch:<versione>

All'avvio il container scrive nel log un riepilogo della configurazione
(database, pool, cluster-id, intervallo); il batch è pronto quando l'health
check risponde ``UP``:

.. code-block:: bash

   docker logs govpay-aca
   curl http://localhost:10001/actuator/health

Esecuzione singola, con la creazione delle tabelle Spring Batch e delle viste
che mancano:

.. code-block:: bash

   docker run --rm \
     -v ./jdbc-drivers:/opt/jdbc-drivers:ro \
     -e GOVPAY_DB_TYPE=postgresql \
     -e GOVPAY_DB_SERVER=dbhost:5432 \
     -e GOVPAY_DB_NAME=govpay \
     -e GOVPAY_DB_USER=govpay \
     -e GOVPAY_DB_PASSWORD=<password> \
     -e GOVPAY_ACA_POP_DB_SKIP=FALSE \
     -e GOVPAY_ACA_BATCH_USA_CRON=true \
     linkitaly/govpay-aca-batch:<versione>

Il file `docker/.env.template <https://github.com/link-it/govpay-aca-batch/blob/3.10.x/docker/.env.template>`__
del repository contiene un esempio delle variabili, da usare con
``docker run --env-file``.

Avvio con Docker Compose
------------------------

Frammento di servizio con lo scheduler interno: l'health check segnala quando
il batch risponde e ``depends_on`` lo fa partire solo dopo il database e il
Giornale degli Eventi, su cui il batch scrive gli eventi
(:ref:`componenti_gde_docker`).

.. code-block:: yaml

   services:
     govpay-aca:
       image: linkitaly/govpay-aca-batch:${BATCH_ACA_VERSION}
       depends_on:
         postgres:   {condition: service_healthy}
         govpay-gde: {condition: service_healthy}
       environment:
         GOVPAY_DB_TYPE: postgresql
         GOVPAY_DB_SERVER: postgres:5432
         GOVPAY_DB_NAME: govpay
         GOVPAY_DB_USER: govpay
         GOVPAY_DB_PASSWORD: ${GOVPAY_DB_PASSWORD}
         GOVPAY_ACA_BATCH_INTERVALLO_CRON: "10"   # minuti
       volumes:
         - ./jdbc-drivers:/opt/jdbc-drivers:ro
         - aca-log:/var/log/govpay-aca
       healthcheck:
         test: ["CMD", "wget", "--quiet", "--tries=1", "--spider", "http://localhost:10001/actuator/health"]
         interval: 30s
         timeout: 10s
         retries: 3
         start_period: 1m
       restart: unless-stopped

   volumes:
     aca-log:

Il core raggiunge il batch sulla rete del progetto: per l'avvio dalla console,
la URL da indicare in ``it.govpay.batch.aca.endpoint.url`` è
``http://govpay-aca:10001/api/batch``.
L'ambiente completo, con il core, il database e tutti i componenti, è
descritto in :ref:`inst_container`.

Esecuzione singola pianificata da un CronJob Kubernetes:

.. code-block:: yaml

   apiVersion: batch/v1
   kind: CronJob
   metadata:
     name: govpay-aca-batch
   spec:
     schedule: "*/10 * * * *"
     concurrencyPolicy: Forbid
     jobTemplate:
       spec:
         template:
           spec:
             containers:
             - name: govpay-aca
               image: linkitaly/govpay-aca-batch:<versione>
               env:
               - name: GOVPAY_ACA_BATCH_USA_CRON
                 value: "true"
               envFrom:
               - configMapRef:
                   name: govpay-aca-config
               - secretRef:
                   name: govpay-aca-secrets
               volumeMounts:
               - name: jdbc-drivers
                 mountPath: /opt/jdbc-drivers
             volumes:
             - name: jdbc-drivers
               persistentVolumeClaim:
                 claimName: govpay-jdbc-drivers
             restartPolicy: OnFailure

Variabili d'ambiente
--------------------

Oltre alle variabili seguenti si possono usare tutte le proprietà di
:ref:`componenti_aca_configurazione` in forma di variabile Spring Boot, per
esempio ``LOGGING_LEVEL_IT_GOVPAY=DEBUG``.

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
   * - ``GOVPAY_ACA_MIN_POOL``
     - no
     - ``2``
     - Connessioni minime inattive del pool.
   * - ``GOVPAY_ACA_MAX_POOL``
     - no
     - ``10``
     - Connessioni massime del pool.
   * - ``GOVPAY_ACA_BATCH_USA_CRON``
     - no
     - \-
     - ``true``, ``si``, ``yes`` o ``1`` (senza distinzione di maiuscole):
       esecuzione singola con il profilo ``cron``, senza server HTTP; il
       container termina a fine job. Altrimenti scheduler interno.
   * - ``GOVPAY_ACA_BATCH_INTERVALLO_CRON``
     - no
     - ``5``
     - Minuti tra la fine di un'esecuzione e l'avvio della successiva con lo
       scheduler interno (imposta ``scheduler.gpdSenderJob.fixedDelayString``).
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
   * - ``GOVPAY_ACA_POP_DB_SKIP``
     - no
     - ``TRUE``
     - ``FALSE`` crea all'avvio le tabelle Spring Batch e le viste del batch
       che mancano. Non aggiorna le viste esistenti.
   * - ``GOVPAY_ACA_DB_CHECK_TABLE``
     - no
     - ``batch_job_execution_context``
     - Tabella che indica che lo schema Spring Batch è già presente.
   * - ``GOVPAY_ACA_LIVE_DB_CHECK_SKIP``
     - no
     - ``FALSE``
     - Salta l'attesa della porta del database prima dell'inizializzazione.
   * - ``GOVPAY_ACA_LIVE_DB_CHECK_MAX_RETRY``
     - no
     - ``30``
     - Tentativi di connessione alla porta del database.
   * - ``GOVPAY_ACA_LIVE_DB_CHECK_SLEEP_TIME``
     - no
     - ``2``
     - Secondi tra un tentativo e l'altro.
   * - ``GOVPAY_ACA_LIVE_DB_CHECK_CONNECT_TIMEOUT``
     - no
     - ``5``
     - Timeout di ogni tentativo di connessione, in secondi.
   * - ``GOVPAY_ACA_READY_DB_CHECK_SKIP``
     - no
     - ``FALSE``
     - Salta la verifica degli oggetti già presenti e crea comunque schema e
       viste.
   * - ``GOVPAY_ACA_READY_DB_CHECK_MAX_RETRY``
     - no
     - ``5``
     - Tentativi della verifica.
   * - ``GOVPAY_ACA_READY_DB_CHECK_SLEEP_TIME``
     - no
     - ``2``
     - Secondi tra un tentativo e l'altro.
   * - ``GOVPAY_ACA_JVM_MAX_RAM_PERCENTAGE``
     - no
     - ``80``
     - ``-XX:MaxRAMPercentage`` della JVM.
   * - ``GOVPAY_ACA_JVM_INITIAL_RAM_PERCENTAGE``
     - no
     - \-
     - ``-XX:InitialRAMPercentage`` della JVM.
   * - ``GOVPAY_ACA_JVM_MIN_RAM_PERCENTAGE``
     - no
     - \-
     - ``-XX:MinRAMPercentage`` della JVM.
   * - ``GOVPAY_ACA_JVM_MAX_METASPACE_SIZE``
     - no
     - \-
     - ``-XX:MaxMetaspaceSize`` della JVM.
   * - ``GOVPAY_ACA_JVM_MAX_DIRECT_MEMORY_SIZE``
     - no
     - \-
     - ``-XX:MaxDirectMemorySize`` della JVM.
   * - ``JAVA_OPTS``
     - no
     - \-
     - Opzioni aggiuntive della JVM.

Le variabili ``GOVPAY_ACA_LIVE_DB_CHECK_*`` e ``GOVPAY_ACA_READY_DB_CHECK_*``
contano solo con ``GOVPAY_ACA_POP_DB_SKIP=FALSE``: senza inizializzazione il
container non attende il database, e in Docker Compose l'ordine di avvio va
garantito con ``depends_on``.

L'identificativo del nodo (``it.govpay.gpd.batch.clusterId``) è impostato
dall'entrypoint, con la variabile ``IT_GOVPAY_GPD_BATCH_CLUSTERID``,
all'indirizzo IP del container o al suo hostname se l'IP non si ricava: un
valore passato dall'esterno con la stessa variabile viene sovrascritto. Le
altre variabili che compaiono negli script dell'immagine (per esempio
``INTERVALLO_MINUTI``, ``HSQLDB_SHA256``, ``GOVPAY_ACA_HOME``) sono interne e
non vanno impostate.

Esempio per Oracle con SID:

.. code-block:: bash

   docker run -d --name govpay-aca -p 10001:10001 \
     -v ./jdbc-drivers:/opt/jdbc-drivers:ro \
     -e GOVPAY_DB_TYPE=oracle \
     -e GOVPAY_DB_SERVER=dbhost:1521 \
     -e GOVPAY_DB_NAME=GOVPAY \
     -e GOVPAY_ORACLE_JDBC_URL_TYPE=sid \
     -e GOVPAY_DB_USER=govpay \
     -e GOVPAY_DB_PASSWORD=<password> \
     linkitaly/govpay-aca-batch:<versione>

.. warning::

   L'API REST e gli endpoint actuator non applicano autenticazione:
   pubblicare la porta ``10001`` solo sulla rete interna dei componenti
   GovPay. In Docker Compose è sufficiente non dichiarare ``ports`` e lasciare
   il servizio sulla rete interna del progetto, da cui il core lo raggiunge.
