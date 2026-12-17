.. _componenti_portal_docker:

Esecuzione con Docker
=====================

L'immagine è pubblicata su Docker Hub come
`linkitaly/govpay-portal-api <https://hub.docker.com/r/linkitaly/govpay-portal-api>`_
per le release e come ``linkitaly/govpay-portal-api-dev`` per le versioni di
sviluppo, a ogni push sui rami di linea. Per GovPay 3.11 serve la linea
``2.1``: finché non c'è una sua release si usa l'immagine di sviluppo
``linkitaly/govpay-portal-api-dev:2.1.0-SNAPSHOT``, aggiornata a ogni push sul
ramo ``3.11.x``. Le immagini ``2.0.x`` sono della linea 3.10.

- **Porte:** ``8080`` per il servizio, ``9090`` per gli endpoint actuator.
- **Driver JDBC:** non inclusi, si montano in ``/opt/jdbc-drivers``
  (:ref:`componenti_portal_dispiegamento`).
- **Log:** sullo standard output e in ``/var/log/govpay-portal/govpay-portal-api.log``.
- **Database supportati dall'immagine:** PostgreSQL, MySQL/MariaDB e Oracle.
- **Scansione delle vulnerabilità dell'immagine:** `docker/SCANSIONE.md <https://github.com/link-it/govpay-portal-api/blob/3.11.x/docker/SCANSIONE.md>`__.

Avvio con docker run
--------------------

.. code-block:: bash

   docker run -d --name govpay-portal -p 8080:8080 -p 9090:9090 \
     -v ./jdbc-drivers:/opt/jdbc-drivers:ro \
     -e GOVPAY_DB_TYPE=postgresql \
     -e GOVPAY_DB_SERVER=dbhost:5432 \
     -e GOVPAY_DB_NAME=govpay \
     -e GOVPAY_DB_USER=govpay \
     -e GOVPAY_DB_PASSWORD=<password> \
     -e GOVPAY_API_PENDENZE_URL=http://govpay.example.org:8080/govpay-api-pendenze/rs/basic/v2 \
     -e GOVPAY_API_PENDENZE_USERNAME=<utente> \
     -e GOVPAY_API_PENDENZE_PASSWORD=<password> \
     -e GOVPAY_API_STAMPE_URL=http://stampe.example.org:10003 \
     linkitaly/govpay-portal-api:<versione>

All'avvio il container scrive nel log un riepilogo della configurazione
(database, pool, mapping ORM, URL dei servizi chiamati); il servizio è pronto
quando l'health check risponde ``UP``:

.. code-block:: bash

   docker logs govpay-portal
   curl http://localhost:9090/actuator/health

Le porte sono pubblicate sull'host solo per la prova: in esercizio il servizio
è raggiunto dal solo reverse proxy che autentica gli utenti.

Aggiunta all'ambiente di esempio
--------------------------------

L'ambiente completo descritto in :ref:`inst_container` non comprende il
portale. Per aggiungerlo:

1. Aggiungere al file ``.env`` la versione dell'immagine e le credenziali
   dell'applicazione GovPay con cui il servizio crea le pendenze:

   .. code-block:: bash

      PORTAL_VERSION=2.1.0-SNAPSHOT
      GOVPAY_PORTAL_USER=gpPortale
      GOVPAY_PORTAL_PASSWORD=CambiaQuestaPassword1!

   L'applicazione va creata in GovPay prima dell'avvio, autorizzata sugli
   Enti e sui tipi pendenza del portale
   (:ref:`componenti_portal_configurazione`). Alla prima release della linea
   ``2.1`` si passa all'immagine ``linkitaly/govpay-portal-api`` con il numero
   di release in ``PORTAL_VERSION``.

2. Aggiungere a ``docker-compose.yml`` il servizio, nella sezione dei
   microservizi:

   .. code-block:: yaml

        govpay-portal:
          image: linkitaly/govpay-portal-api-dev:${PORTAL_VERSION}
          depends_on:
            postgres:      {condition: service_healthy}
            core:          {condition: service_healthy}
            govpay-stampe: {condition: service_healthy}
          environment:
            <<: *db-env
            GOVPAY_API_PENDENZE_URL: "http://core:8080/govpay-api-pendenze/rs/basic/v2"
            GOVPAY_API_PENDENZE_USERNAME: ${GOVPAY_PORTAL_USER}
            GOVPAY_API_PENDENZE_PASSWORD: ${GOVPAY_PORTAL_PASSWORD}
            GOVPAY_API_STAMPE_URL: "http://govpay-stampe:10003"
            LOGGING_LEVEL_IT_GOVPAY: ${GOVPAY_LOG_LEVEL}
          healthcheck:
            test: ["CMD", "wget", "--quiet", "--tries=1", "--spider", "http://localhost:9090/actuator/health"]
            interval: 30s
            timeout: 10s
            retries: 3
            start_period: 1m
          volumes:
            - portal-log:/var/log/govpay-portal
            - *jdbc-volume
          restart: unless-stopped
          networks: [govpay]

3. Aggiungere il volume di log all'elenco ``volumes`` in fondo al file:

   .. code-block:: yaml

      volumes:
        # ... volumi esistenti
        portal-log:

Il servizio non pubblica porte sull'host: il reverse proxy che autentica gli
utenti va aggiunto alla rete ``govpay`` e inoltra le richieste a
``http://govpay-portal:8080``, con gli header ``X-SPID-*``.

Variabili d'ambiente
--------------------

Oltre alle variabili seguenti si possono usare tutte le proprietà di
:ref:`componenti_portal_configurazione` in forma di variabile Spring Boot, per
esempio ``GOVPAY_SECURITY_LOGINREDIRECTURLS_PORTALE=https://...`` o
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
   * - ``GOVPAY_PORTAL_MIN_POOL``
     - no
     - ``2``
     - Connessioni minime inattive del pool.
   * - ``GOVPAY_PORTAL_MAX_POOL``
     - no
     - ``5``
     - Connessioni massime del pool.
   * - ``GOVPAY_API_PENDENZE_URL``
     - sì, per i pagamenti spontanei
     - \-
     - URL base dell'API Pendenze v2 di GovPay (``govpay.pendenze.base-url``).
   * - ``GOVPAY_API_PENDENZE_USERNAME``
     - sì, per i pagamenti spontanei
     - \-
     - Utente dell'applicazione GovPay (``govpay.pendenze.username``).
   * - ``GOVPAY_API_PENDENZE_PASSWORD``
     - sì, per i pagamenti spontanei
     - \-
     - Password dell'applicazione GovPay (``govpay.pendenze.password``).
   * - ``GOVPAY_API_STAMPE_URL``
     - sì, per i PDF
     - \-
     - URL base di govpay-stampe-api (``govpay.stampe.base-url``).
   * - ``GOVPAY_API_STAMPE_PAY_ON_WEBSITE``
     - no
     - ``false``
     - ``true`` se l'avviso si può pagare dal portale dell'ente
       (``govpay.stampe.pay-on-website``).
   * - ``SERVER_PORT``
     - no
     - ``8080``
     - Porta HTTP del servizio.
   * - ``MANAGEMENT_SERVER_PORT``
     - no
     - ``9090``
     - Porta degli endpoint actuator.
   * - ``CLUSTER_ID``
     - no
     - ``portal-api``
     - Identificativo del nodo negli eventi del Giornale degli Eventi.
   * - ``LOG_LEVEL_REFRESH_INTERVAL``
     - no
     - ``60s``
     - Intervallo di rilettura dei livelli di log dal database.
   * - ``PORTAL_TIME_ZONE``
     - no
     - ``Europe/Rome``
     - Fuso orario dell'applicazione (``portal.time-zone``).
   * - ``TZ``
     - no
     - ``Europe/Rome``
     - Fuso orario del sistema operativo del container.
   * - ``LOGGING_FILE_NAME``
     - no
     - ``/var/log/govpay-portal/govpay-portal-api.log``
     - File di log.
   * - ``GOVPAY_PORTAL_JVM_MAX_RAM_PERCENTAGE``
     - no
     - ``80``
     - ``-XX:MaxRAMPercentage`` della JVM.
   * - ``GOVPAY_PORTAL_JVM_INITIAL_RAM_PERCENTAGE``
     - no
     - \-
     - ``-XX:InitialRAMPercentage`` della JVM.
   * - ``GOVPAY_PORTAL_JVM_MIN_RAM_PERCENTAGE``
     - no
     - \-
     - ``-XX:MinRAMPercentage`` della JVM.
   * - ``GOVPAY_PORTAL_JVM_MAX_METASPACE_SIZE``
     - no
     - \-
     - ``-XX:MaxMetaspaceSize`` della JVM.
   * - ``GOVPAY_PORTAL_JVM_MAX_DIRECT_MEMORY_SIZE``
     - no
     - \-
     - ``-XX:MaxDirectMemorySize`` della JVM.
   * - ``JAVA_OPTS``
     - no
     - \-
     - Opzioni aggiuntive della JVM.

Esempio per Oracle con SID:

.. code-block:: bash

   docker run -d --name govpay-portal \
     -v ./jdbc-drivers:/opt/jdbc-drivers:ro \
     -e GOVPAY_DB_TYPE=oracle \
     -e GOVPAY_DB_SERVER=dbhost:1521 \
     -e GOVPAY_DB_NAME=GOVPAY \
     -e GOVPAY_ORACLE_JDBC_URL_TYPE=sid \
     -e GOVPAY_DB_USER=govpay \
     -e GOVPAY_DB_PASSWORD=<password> \
     -e GOVPAY_API_PENDENZE_URL=http://govpay.example.org:8080/govpay-api-pendenze/rs/basic/v2 \
     -e GOVPAY_API_PENDENZE_USERNAME=<utente> \
     -e GOVPAY_API_PENDENZE_PASSWORD=<password> \
     -e GOVPAY_API_STAMPE_URL=http://stampe.example.org:10003 \
     linkitaly/govpay-portal-api:<versione>

.. warning::

   Una richiesta con l'header ``X-SPID-FISCALNUMBER`` è considerata
   autenticata: la porta ``8080`` va raggiunta solo dal reverse proxy, la
   ``9090`` solo dal monitoraggio. In Docker Compose è sufficiente non
   dichiarare ``ports`` e lasciare il servizio sulla rete interna del
   progetto.
