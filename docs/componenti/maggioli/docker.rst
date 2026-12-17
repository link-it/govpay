.. _componenti_maggioli_docker:

Esecuzione con Docker
=====================

L'immagine è pubblicata su Docker Hub come
`linkitaly/govpay-maggioli-jppa <https://hub.docker.com/r/linkitaly/govpay-maggioli-jppa>`_
per le release e come ``linkitaly/govpay-maggioli-jppa-dev`` per le versioni di
sviluppo, a ogni push sui rami di linea.

- **Porta:** ``10001``, con lo scheduler interno.
- **Driver JDBC:** non inclusi, si montano in ``/opt/jdbc-drivers``
  (:ref:`componenti_maggioli_dispiegamento`).
- **Log:** sullo standard output e in
  ``/var/log/govpay-maggioli-jppa/govpay-maggioli-jppa.log``.
- **Database supportati dall'immagine:** PostgreSQL, MySQL/MariaDB, Oracle e
  SQL Server.
- **Script SQL:** quelli di ``sql.zip``, in ``/opt/sql``.
- **Costruzione dell'immagine in locale:** script ``docker/build_image.sh``,
  descritto con la scansione delle vulnerabilità in
  `docker/SCANSIONE.md <https://github.com/link-it/govpay-maggioli-jppa/blob/3.10.x/docker/SCANSIONE.md>`__.

Avvio con docker run
--------------------

.. code-block:: bash

   docker run -d --name govpay-maggioli-jppa -p 10001:10001 \
     -v ./jdbc-drivers:/opt/jdbc-drivers:ro \
     -e GOVPAY_DB_TYPE=postgresql \
     -e GOVPAY_DB_SERVER=dbhost:5432 \
     -e GOVPAY_DB_NAME=govpay \
     -e GOVPAY_DB_USER=govpay \
     -e GOVPAY_DB_PASSWORD=<password> \
     linkitaly/govpay-maggioli-jppa:<versione>

All'avvio il container scrive nel log la modalità di esecuzione, l'intervallo
dello scheduler e un riepilogo della configurazione (database, pool, cluster
id); il servizio è pronto quando l'health check risponde ``UP``:

.. code-block:: bash

   docker logs govpay-maggioli-jppa
   curl http://localhost:10001/actuator/health

Per creare all'avvio le tabelle del batch che mancano, aggiungere
``-e GOVPAY_MAGGIOLI_JPPA_POP_DB_SKIP=FALSE``: il container attende che la
porta del database risponda, verifica separatamente le tabelle Spring Batch e
``jppa_notifiche`` ed esegue solo gli script delle tabelle assenti.

Esecuzione singola
------------------

Con ``GOVPAY_MAGGIOLI_JPPA_BATCH_USA_CRON=true`` il container esegue il job una
volta con il profilo ``cron``, senza server HTTP, e termina: va pianificato
dall'esterno, per esempio con un CronJob Kubernetes o con il cron del sistema.

.. code-block:: bash

   docker run --rm \
     -v ./jdbc-drivers:/opt/jdbc-drivers:ro \
     -e GOVPAY_DB_TYPE=postgresql \
     -e GOVPAY_DB_SERVER=dbhost:5432 \
     -e GOVPAY_DB_NAME=govpay \
     -e GOVPAY_DB_USER=govpay \
     -e GOVPAY_DB_PASSWORD=<password> \
     -e GOVPAY_MAGGIOLI_JPPA_BATCH_USA_CRON=true \
     linkitaly/govpay-maggioli-jppa:<versione>

L'esito si ricava dai log (:ref:`componenti_maggioli_esecuzione`).

Avvio con Docker Compose
------------------------

Frammento di servizio con lo scheduler interno, che parte solo quando il
database e il GDE sono pronti, perché il batch vi scrive gli eventi:

.. code-block:: yaml

   services:
     govpay-maggioli-jppa:
       image: linkitaly/govpay-maggioli-jppa:${BATCH_MAGGIOLI_VERSION}
       depends_on:
         postgres:   {condition: service_healthy}
         govpay-gde: {condition: service_healthy}
       environment:
         GOVPAY_DB_TYPE: postgresql
         GOVPAY_DB_SERVER: postgres:5432
         GOVPAY_DB_NAME: govpay
         GOVPAY_DB_USER: govpay
         GOVPAY_DB_PASSWORD: ${GOVPAY_DB_PASSWORD}
         GOVPAY_MAGGIOLI_JPPA_BATCH_INTERVALLO_CRON: 60
       volumes:
         - ./jdbc-drivers:/opt/jdbc-drivers:ro
         - ./logs:/var/log/govpay-maggioli-jppa
       healthcheck:
         test: ["CMD", "wget", "--quiet", "--tries=1", "--spider", "http://localhost:10001/actuator/health"]
         interval: 30s
         timeout: 10s
         retries: 3
         start_period: 1m
       restart: unless-stopped

Il servizio ``govpay-gde`` deve avere a sua volta un health check
(:ref:`componenti_gde_docker`). Nella stessa rete, la Base URL da indicare in
GovPay (``it.govpay.batch.maggioli.endpoint.url``) è
``http://govpay-maggioli-jppa:10001/api/batch``.

L'ambiente completo, con il core, il database e tutti i componenti, è
descritto in :ref:`inst_container`.

Variabili d'ambiente
--------------------

Oltre alle variabili seguenti si possono usare tutte le proprietà di
:ref:`componenti_maggioli_configurazione` in forma di variabile Spring Boot,
per esempio ``GOVPAY_BATCH_THREADPOOLSIZE=10`` o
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
   * - ``GOVPAY_MAGGIOLI_JPPA_MIN_POOL``
     - no
     - ``2``
     - Connessioni minime inattive del pool.
   * - ``GOVPAY_MAGGIOLI_JPPA_MAX_POOL``
     - no
     - ``10``
     - Connessioni massime del pool.
   * - ``GOVPAY_MAGGIOLI_JPPA_BATCH_USA_CRON``
     - no
     - \-
     - ``true``, ``si``, ``yes`` o ``1``, senza distinzione di maiuscole:
       esecuzione singola con il profilo ``cron``, senza server HTTP; il
       container termina a fine job. Altrimenti scheduler interno.
   * - ``GOVPAY_MAGGIOLI_JPPA_BATCH_INTERVALLO_CRON``
     - no
     - ``120``
     - Minuti tra la fine di un'esecuzione e l'avvio della successiva con lo
       scheduler interno, convertiti in
       ``SCHEDULER_MAGGIOLIJPPANOTIFICATIONJOB_FIXEDDELAYSTRING``. Un valore non
       numerico o zero blocca l'avvio.
   * - ``SCHEDULER_MAGGIOLIJPPANOTIFICATIONJOB_FIXEDDELAYSTRING``
     - no
     - \-
     - Intervallo in ms; se impostata ha la precedenza su
       ``GOVPAY_MAGGIOLI_JPPA_BATCH_INTERVALLO_CRON``, che viene ignorata con un
       avviso.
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
   * - ``GOVPAY_MAGGIOLI_JPPA_POP_DB_SKIP``
     - no
     - ``TRUE``
     - ``FALSE`` crea all'avvio le tabelle che mancano: lo schema Spring Batch
       se non esiste la tabella indicata da
       ``GOVPAY_MAGGIOLI_JPPA_DB_CHECK_TABLE``, ``jppa_notifiche`` se non
       esiste. Le due verifiche sono separate perché le tabelle Spring Batch
       possono essere già state create da un altro batch GovPay.
   * - ``GOVPAY_MAGGIOLI_JPPA_DB_CHECK_TABLE``
     - no
     - ``batch_job_execution_context``
     - Tabella che indica che lo schema Spring Batch è già presente.
   * - ``GOVPAY_MAGGIOLI_JPPA_LIVE_DB_CHECK_SKIP``
     - no
     - ``FALSE``
     - Salta l'attesa della porta del database prima dell'inizializzazione.
   * - ``GOVPAY_MAGGIOLI_JPPA_LIVE_DB_CHECK_MAX_RETRY``
     - no
     - ``30``
     - Tentativi di connessione alla porta del database.
   * - ``GOVPAY_MAGGIOLI_JPPA_LIVE_DB_CHECK_SLEEP_TIME``
     - no
     - ``2``
     - Secondi tra un tentativo e l'altro.
   * - ``GOVPAY_MAGGIOLI_JPPA_LIVE_DB_CHECK_CONNECT_TIMEOUT``
     - no
     - ``5``
     - Timeout di ogni tentativo di connessione, in secondi.
   * - ``GOVPAY_MAGGIOLI_JPPA_READY_DB_CHECK_SKIP``
     - no
     - ``FALSE``
     - Salta le verifiche delle tabelle ed esegue comunque entrambi gli
       script.
   * - ``GOVPAY_MAGGIOLI_JPPA_READY_DB_CHECK_MAX_RETRY``
     - no
     - ``5``
     - Tentativi di ciascuna verifica delle tabelle.
   * - ``GOVPAY_MAGGIOLI_JPPA_READY_DB_CHECK_SLEEP_TIME``
     - no
     - ``2``
     - Secondi tra un tentativo e l'altro.
   * - ``GOVPAY_MAGGIOLI_JPPA_JVM_MAX_RAM_PERCENTAGE``
     - no
     - ``80``
     - ``-XX:MaxRAMPercentage`` della JVM.
   * - ``GOVPAY_MAGGIOLI_JPPA_JVM_INITIAL_RAM_PERCENTAGE``
     - no
     - \-
     - ``-XX:InitialRAMPercentage`` della JVM.
   * - ``GOVPAY_MAGGIOLI_JPPA_JVM_MIN_RAM_PERCENTAGE``
     - no
     - \-
     - ``-XX:MinRAMPercentage`` della JVM.
   * - ``GOVPAY_MAGGIOLI_JPPA_JVM_MAX_METASPACE_SIZE``
     - no
     - \-
     - ``-XX:MaxMetaspaceSize`` della JVM.
   * - ``GOVPAY_MAGGIOLI_JPPA_JVM_MAX_DIRECT_MEMORY_SIZE``
     - no
     - \-
     - ``-XX:MaxDirectMemorySize`` della JVM.
   * - ``JAVA_OPTS``
     - no
     - \-
     - Opzioni aggiuntive della JVM.

L'immagine imposta anche ``GOVPAY_BATCH_ENABLED=true``,
``GOVPAY_BATCH_THREAD_POOL_SIZE=5``, ``GOVPAY_BATCH_CHUNK_SIZE=100`` e
``GOVPAY_BATCH_MAX_RETRIES=5`` (uguali ai default), i parametri Hikari indicati
in :ref:`componenti_maggioli_configurazione` e ``LOGGING_FILE_NAME``.

L'identificativo del nodo (``govpay.batch.cluster-id``) è impostato
dall'entrypoint, con la variabile ``GOVPAY_BATCH_CLUSTER_ID``, all'indirizzo IP
del container o al suo hostname se l'IP non si ricava: un valore passato
dall'esterno viene sovrascritto.

Esempio per Oracle con SID:

.. code-block:: bash

   docker run -d --name govpay-maggioli-jppa -p 10001:10001 \
     -v ./jdbc-drivers:/opt/jdbc-drivers:ro \
     -e GOVPAY_DB_TYPE=oracle \
     -e GOVPAY_DB_SERVER=dbhost:1521 \
     -e GOVPAY_DB_NAME=GOVPAY \
     -e GOVPAY_ORACLE_JDBC_URL_TYPE=sid \
     -e GOVPAY_DB_USER=govpay \
     -e GOVPAY_DB_PASSWORD=<password> \
     linkitaly/govpay-maggioli-jppa:<versione>

.. warning::

   L'API REST del batch e gli endpoint actuator non applicano autenticazione:
   pubblicare la porta ``10001`` solo sulla rete interna dei componenti
   GovPay. In Docker Compose è sufficiente non dichiarare ``ports`` e lasciare
   il servizio sulla rete interna del progetto.
