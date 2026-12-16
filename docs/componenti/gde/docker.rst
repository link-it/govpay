.. _componenti_gde_docker:

Esecuzione con Docker
=====================

L'immagine è pubblicata su Docker Hub come
`linkitaly/govpay-gde-api <https://hub.docker.com/r/linkitaly/govpay-gde-api>`_
per le release e come ``linkitaly/govpay-gde-api-dev`` per le versioni di
sviluppo, a ogni push sui rami di linea.

- **Porta:** ``10002``.
- **Driver JDBC:** non inclusi, si montano in ``/opt/jdbc-drivers``
  (:ref:`componenti_gde_dispiegamento`).
- **Log:** sullo standard output e in ``/var/log/govpay-gde/govpay-gde-api.log``.
- **Database supportati dall'immagine:** PostgreSQL, MySQL/MariaDB e Oracle.
- **Costruzione dell'immagine in locale:** `docker/DOCKER.md <https://github.com/link-it/govpay-gde-api/blob/3.10.x/docker/DOCKER.md>`__.

Avvio con docker run
--------------------

.. code-block:: bash

   docker run -d --name govpay-gde -p 10002:10002 \
     -v ./jdbc-drivers:/opt/jdbc-drivers:ro \
     -e GOVPAY_DB_TYPE=postgresql \
     -e GOVPAY_DB_SERVER=dbhost:5432 \
     -e GOVPAY_DB_NAME=govpay \
     -e GOVPAY_DB_USER=govpay \
     -e GOVPAY_DB_PASSWORD=<password> \
     linkitaly/govpay-gde-api:<versione>

All'avvio il container scrive nel log un riepilogo della configurazione
(database, pool, mapping ORM); il servizio è pronto quando l'health check
risponde ``UP``:

.. code-block:: bash

   docker logs govpay-gde
   curl http://localhost:10002/actuator/health

Avvio con Docker Compose
------------------------

Frammento di servizio, con l'health check che permette ai componenti che
scrivono eventi di partire solo quando il GDE risponde:

.. code-block:: yaml

   services:
     govpay-gde:
       image: linkitaly/govpay-gde-api:${GDE_VERSION}
       environment:
         GOVPAY_DB_TYPE: postgresql
         GOVPAY_DB_SERVER: postgres:5432
         GOVPAY_DB_NAME: govpay
         GOVPAY_DB_USER: govpay
         GOVPAY_DB_PASSWORD: ${GOVPAY_DB_PASSWORD}
       volumes:
         - ./jdbc-drivers:/opt/jdbc-drivers:ro
         - ./logs:/var/log/govpay-gde
       healthcheck:
         test: ["CMD", "wget", "--quiet", "--tries=1", "--spider", "http://localhost:10002/actuator/health"]
         interval: 30s
         timeout: 10s
         retries: 3
         start_period: 1m
       restart: unless-stopped

Nei servizi che scrivono eventi:

.. code-block:: yaml

       depends_on:
         govpay-gde: {condition: service_healthy}

L'ambiente completo, con il core, il database e tutti i componenti, è
descritto in :ref:`inst_container`.

Variabili d'ambiente
--------------------

Oltre alle variabili seguenti si possono usare tutte le proprietà di
:ref:`componenti_gde_configurazione` in forma di variabile Spring Boot, per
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
     - Tipo di database: ``postgresql``, ``mysql``, ``mariadb``, ``oracle``.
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
     - Password del database.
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
   * - ``GOVPAY_GDE_MIN_POOL``
     - no
     - ``2``
     - Connessioni minime inattive del pool.
   * - ``GOVPAY_GDE_MAX_POOL``
     - no
     - ``5``
     - Connessioni massime del pool.
   * - ``SERVER_PORT``
     - no
     - ``10002``
     - Porta HTTP del servizio.
   * - ``MANAGEMENT_SERVER_PORT``
     - no
     - porta del servizio
     - Porta dedicata agli endpoint actuator.
   * - ``MANAGEMENT_ENDPOINTS``
     - no
     - ``health,prometheus``
     - Endpoint actuator esposti.
   * - ``GOVPAY_GDE_JVM_MAX_RAM_PERCENTAGE``
     - no
     - ``80``
     - ``-XX:MaxRAMPercentage`` della JVM.
   * - ``GOVPAY_GDE_JVM_INITIAL_RAM_PERCENTAGE``
     - no
     - \-
     - ``-XX:InitialRAMPercentage`` della JVM.
   * - ``GOVPAY_GDE_JVM_MIN_RAM_PERCENTAGE``
     - no
     - \-
     - ``-XX:MinRAMPercentage`` della JVM.
   * - ``GOVPAY_GDE_JVM_MAX_METASPACE_SIZE``
     - no
     - \-
     - ``-XX:MaxMetaspaceSize`` della JVM.
   * - ``GOVPAY_GDE_JVM_MAX_DIRECT_MEMORY_SIZE``
     - no
     - \-
     - ``-XX:MaxDirectMemorySize`` della JVM.
   * - ``JAVA_OPTS``
     - no
     - \-
     - Opzioni aggiuntive della JVM.

Esempio per Oracle con SID:

.. code-block:: bash

   docker run -d --name govpay-gde -p 10002:10002 \
     -v ./jdbc-drivers:/opt/jdbc-drivers:ro \
     -e GOVPAY_DB_TYPE=oracle \
     -e GOVPAY_DB_SERVER=dbhost:1521 \
     -e GOVPAY_DB_NAME=GOVPAY \
     -e GOVPAY_ORACLE_JDBC_URL_TYPE=sid \
     -e GOVPAY_DB_USER=govpay \
     -e GOVPAY_DB_PASSWORD=<password> \
     linkitaly/govpay-gde-api:<versione>

.. warning::

   Il servizio non applica autenticazione: pubblicare la porta ``10002``
   solo sulla rete interna dei componenti GovPay. In Docker Compose è
   sufficiente non dichiarare ``ports`` e lasciare il servizio sulla rete
   interna del progetto.
