.. _componenti_iban_docker:

Esecuzione con Docker
=====================

L'immagine è pubblicata su Docker Hub come
`linkitaly/govpay-iban-batch <https://hub.docker.com/r/linkitaly/govpay-iban-batch>`_
per le release e come ``linkitaly/govpay-iban-batch-dev`` per le versioni di
sviluppo, a ogni push su ``main`` e sui rami di linea.

- **Porta:** ``10001``, con lo scheduler interno.
- **Driver JDBC:** non inclusi, si montano in ``/opt/jdbc-drivers``
  (:ref:`componenti_iban_dispiegamento`).
- **Report CSV:** vanno scritti su un volume, altrimenti si perdono al
  riavvio del container; la directory montata deve essere scrivibile
  dall'utente ``govpay`` del container.
- **Log:** sullo standard output e in ``/var/log/govpay-iban/govpay-iban.log``.
- **Database supportati dall'immagine:** PostgreSQL, MySQL/MariaDB, Oracle e
  SQL Server.
- **Fuso orario:** ``Europe/Rome``.
- **Costruzione dell'immagine in locale:** `docker/DOCKER.md <https://github.com/link-it/govpay-iban-batch/blob/3.11.x/docker/DOCKER.md>`__.

Avvio con docker run
--------------------

.. code-block:: bash

   docker run -d --name govpay-iban-batch -p 10001:10001 \
     -v ./jdbc-drivers:/opt/jdbc-drivers:ro \
     -v ./report:/var/govpay-iban/report \
     -e GOVPAY_DB_TYPE=postgresql \
     -e GOVPAY_DB_SERVER=dbhost:5432 \
     -e GOVPAY_DB_NAME=govpay \
     -e GOVPAY_DB_USER=govpay \
     -e GOVPAY_DB_PASSWORD=<password> \
     -e GOVPAY_REPORT_DIR=/var/govpay-iban/report \
     linkitaly/govpay-iban-batch:<versione>

All'avvio il container scrive nel log un riepilogo della configurazione
(database, pool, cluster-id, memoria della JVM); il servizio è pronto quando
l'health check risponde ``UP``:

.. code-block:: bash

   docker logs govpay-iban-batch
   curl http://localhost:10001/actuator/health

Con lo scheduler interno la prima esecuzione del job parte subito dopo
l'avvio.

Avvio con Docker Compose
------------------------

Frammento di servizio, con l'health check e la partenza solo dopo che il
database è pronto e il GDE risponde, così gli eventi del primo ciclo non
vanno persi:

.. code-block:: yaml

   services:
     govpay-iban:
       image: linkitaly/govpay-iban-batch:${BATCH_IBAN_VERSION}
       depends_on:
         postgres:   {condition: service_healthy}
         govpay-gde: {condition: service_healthy}
       environment:
         GOVPAY_DB_TYPE: postgresql
         GOVPAY_DB_SERVER: postgres:5432
         GOVPAY_DB_NAME: govpay
         GOVPAY_DB_USER: govpay
         GOVPAY_DB_PASSWORD: ${GOVPAY_DB_PASSWORD}
         GOVPAY_REPORT_DIR: /var/govpay-iban/report
       volumes:
         - ./jdbc-drivers:/opt/jdbc-drivers:ro
         - ./report:/var/govpay-iban/report
         - ./logs:/var/log/govpay-iban
       healthcheck:
         test: ["CMD", "wget", "--quiet", "--tries=1", "--spider", "http://localhost:10001/actuator/health"]
         interval: 30s
         timeout: 10s
         retries: 3
         start_period: 1m
       restart: unless-stopped

Il servizio ``govpay-gde`` è descritto in :ref:`componenti_gde_docker`.
L'ambiente completo, con il core, il database e tutti i componenti, è
descritto in :ref:`inst_container`. Nella stessa rete Docker la URL dell'API
del batch, da indicare in GovPay (:ref:`componenti_iban_configurazione`), è
``http://govpay-iban:10001/api/batch``.

Esecuzione singola
------------------

Con ``GOVPAY_IBAN_BATCH_USA_CRON=true`` il container esegue il job una volta,
con il profilo ``cron``, senza server HTTP, e termina a fine job: va
pianificato dall'esterno, per esempio con un CronJob Kubernetes o un cron
dell'host. In questa modalità non ci sono API REST, health check né metriche,
quindi il frammento precedente va usato senza ``healthcheck`` e senza
``restart``.

.. code-block:: bash

   docker run --rm \
     -v ./jdbc-drivers:/opt/jdbc-drivers:ro \
     -v ./report:/var/govpay-iban/report \
     -e GOVPAY_DB_TYPE=postgresql \
     -e GOVPAY_DB_SERVER=dbhost:5432 \
     -e GOVPAY_DB_NAME=govpay \
     -e GOVPAY_DB_USER=govpay \
     -e GOVPAY_DB_PASSWORD=<password> \
     -e GOVPAY_REPORT_DIR=/var/govpay-iban/report \
     -e GOVPAY_IBAN_BATCH_USA_CRON=true \
     linkitaly/govpay-iban-batch:<versione>

Creazione delle tabelle Spring Batch
------------------------------------

Con ``GOVPAY_IBAN_POP_DB_SKIP=FALSE`` l'entrypoint, prima di avviare il
batch, attende che la porta del database risponda, verifica se esiste la
tabella ``GOVPAY_IBAN_DB_CHECK_TABLE`` e, se manca, crea le tabelle Spring
Batch con lo script del database in uso. Le tabelle di cache
``pagopa_iban_cache`` e ``pagopa_ec_cache`` non sono create: vanno create con
lo script SQL di GovPay (:ref:`componenti_iban_dispiegamento`). Se lo
schema del database è stato creato con lo script completo del rilascio, come
nell'esempio di :ref:`inst_container`, non serve.

Variabili d'ambiente
--------------------

Oltre alle variabili seguenti si possono usare tutte le proprietà di
:ref:`componenti_iban_configurazione` in forma di variabile Spring Boot, per
esempio ``GOVPAY_REPORT_INVIA_MAIL=true``,
``GOVPAY_REPORT_DESTINATARIO=operatore@ente.it`` o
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
       ``encrypt=true;trustServerCertificate=true``.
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
   * - ``GOVPAY_IBAN_MIN_POOL``
     - no
     - ``2``
     - Connessioni minime inattive del pool.
   * - ``GOVPAY_IBAN_MAX_POOL``
     - no
     - ``10``
     - Connessioni massime del pool.
   * - ``GOVPAY_IBAN_BATCH_USA_CRON``
     - no
     - \-
     - ``true``, ``si``, ``yes`` o ``1`` (senza distinzione di maiuscole):
       esecuzione singola con il profilo ``cron``. Altrimenti scheduler
       interno.
   * - ``GOVPAY_IBAN_BATCH_INTERVALLO_CRON``
     - no
     - ``120``
     - Minuti tra un'esecuzione e l'altra con lo scheduler interno; un valore
       non numerico o zero blocca l'avvio.
   * - ``SCHEDULER_IBANCHECKJOB_FIXEDDELAYSTRING``
     - no
     - da ``GOVPAY_IBAN_BATCH_INTERVALLO_CRON``
     - Intervallo in millisecondi; se impostata ha la precedenza e
       ``GOVPAY_IBAN_BATCH_INTERVALLO_CRON`` viene ignorata.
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
   * - ``GOVPAY_IBAN_POP_DB_SKIP``
     - no
     - ``TRUE``
     - ``FALSE`` crea all'avvio le tabelle Spring Batch, se la tabella
       ``GOVPAY_IBAN_DB_CHECK_TABLE`` non esiste.
   * - ``GOVPAY_IBAN_DB_CHECK_TABLE``
     - no
     - ``batch_job_execution_context``
     - Tabella che indica che lo schema Spring Batch è già presente.
   * - ``GOVPAY_IBAN_LIVE_DB_CHECK_SKIP``
     - no
     - ``FALSE``
     - Salta l'attesa della porta del database prima della creazione delle
       tabelle.
   * - ``GOVPAY_IBAN_LIVE_DB_CHECK_MAX_RETRY``
     - no
     - ``30``
     - Tentativi di connessione alla porta del database.
   * - ``GOVPAY_IBAN_LIVE_DB_CHECK_SLEEP_TIME``
     - no
     - ``2``
     - Secondi tra un tentativo e l'altro.
   * - ``GOVPAY_IBAN_LIVE_DB_CHECK_CONNECT_TIMEOUT``
     - no
     - ``5``
     - Timeout di ogni tentativo di connessione, in secondi.
   * - ``GOVPAY_IBAN_READY_DB_CHECK_SKIP``
     - no
     - ``FALSE``
     - Salta la verifica della tabella e crea comunque lo schema.
   * - ``GOVPAY_IBAN_READY_DB_CHECK_MAX_RETRY``
     - no
     - ``5``
     - Tentativi della verifica della tabella.
   * - ``GOVPAY_IBAN_READY_DB_CHECK_SLEEP_TIME``
     - no
     - ``2``
     - Secondi tra un tentativo e l'altro.
   * - ``GOVPAY_IBAN_JVM_MAX_RAM_PERCENTAGE``
     - no
     - ``80``
     - ``-XX:MaxRAMPercentage`` della JVM.
   * - ``GOVPAY_IBAN_JVM_INITIAL_RAM_PERCENTAGE``
     - no
     - \-
     - ``-XX:InitialRAMPercentage`` della JVM.
   * - ``GOVPAY_IBAN_JVM_MIN_RAM_PERCENTAGE``
     - no
     - \-
     - ``-XX:MinRAMPercentage`` della JVM.
   * - ``GOVPAY_IBAN_JVM_MAX_METASPACE_SIZE``
     - no
     - \-
     - ``-XX:MaxMetaspaceSize`` della JVM.
   * - ``GOVPAY_IBAN_JVM_MAX_DIRECT_MEMORY_SIZE``
     - no
     - \-
     - ``-XX:MaxDirectMemorySize`` della JVM.
   * - ``JAVA_OPTS``
     - no
     - \-
     - Opzioni aggiuntive della JVM.

L'identificativo del nodo (``govpay.batch.cluster-id``) è impostato
dall'entrypoint, con la variabile ``GOVPAY_BATCH_CLUSTER_ID``, all'indirizzo
IP del container o al suo hostname se l'IP non si ricava: un valore passato
dall'esterno viene sovrascritto. Le altre variabili che compaiono negli script
dell'immagine sono interne e non vanno impostate.

``GOVPAY_IBAN_GDE_URL``, citata in versioni precedenti della documentazione,
non ha effetto: l'invio al GDE si configura con il connettore del Giornale
degli Eventi in GovPay e, se la variabile è impostata, l'entrypoint lo segnala
con un avviso.

Esempio per Oracle con SID:

.. code-block:: bash

   docker run -d --name govpay-iban-batch -p 10001:10001 \
     -v ./jdbc-drivers:/opt/jdbc-drivers:ro \
     -v ./report:/var/govpay-iban/report \
     -e GOVPAY_DB_TYPE=oracle \
     -e GOVPAY_DB_SERVER=dbhost:1521 \
     -e GOVPAY_DB_NAME=GOVPAY \
     -e GOVPAY_ORACLE_JDBC_URL_TYPE=sid \
     -e GOVPAY_DB_USER=govpay \
     -e GOVPAY_DB_PASSWORD=<password> \
     -e GOVPAY_REPORT_DIR=/var/govpay-iban/report \
     linkitaly/govpay-iban-batch:<versione>

.. warning::

   Il servizio non applica autenticazione: chiunque raggiunga la porta
   ``10001`` può avviare o fermare il job e leggere le metriche. Pubblicarla
   solo sulla rete interna dei componenti GovPay; in Docker Compose è
   sufficiente non dichiarare ``ports`` e lasciare il servizio sulla rete
   interna del progetto. In produzione conviene spostare gli endpoint
   actuator su una porta dedicata con ``MANAGEMENT_SERVER_PORT``, raggiungibile
   solo dalla rete di monitoraggio.
