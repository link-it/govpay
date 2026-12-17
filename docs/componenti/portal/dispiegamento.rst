.. _componenti_portal_dispiegamento:

Dispiegamento
=============

Il servizio è distribuito in tre forme: un jar eseguibile, da avviare
direttamente o come servizio di sistema, un war da installare su application
server e un'immagine Docker, descritta in :ref:`componenti_portal_docker`.

Requisiti:

- JDK 21;
- il database di GovPay già installato, con lo schema 3.11.0 o successivo: il
  servizio non crea lo schema;
- per i pagamenti spontanei, l'API Pendenze di GovPay e un'applicazione
  GovPay con cui chiamarla; per i PDF, govpay-stampe-api
  (:ref:`componenti_portal_configurazione`);
- per le operazioni riservate, un reverse proxy che autentica l'utente e
  inoltra gli header ``X-SPID-*``.

Artefatti
---------

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Origine
     - Dove si trova
   * - Release
     - Allegati alla `release GitHub
       <https://github.com/link-it/govpay-portal-api/releases>`_ come
       ``govpay-portal-api-<versione>.jar`` e ``govpay-portal-api-<versione>.war``.
       Per GovPay 3.11 servono le release ``2.1.x``, non ancora pubblicate.
   * - Sviluppo (versione SNAPSHOT)
     - Nell'immagine ``linkitaly/govpay-portal-api-dev:<versione>``, in
       ``/opt/govpay-portal/govpay-portal-api.jar``; per la linea 3.11 il tag
       è ``2.1.0-SNAPSHOT``.
   * - Qualsiasi build
     - Artifact ``govpay-portal-api`` della run di GitHub Actions (conservato
       90 giorni).
   * - Build locale
     - ``mvn clean install -P jar`` oppure ``-P war`` (JDK 21, Maven 3.8.1 o
       successivo), in ``target/govpay-portal-api.jar`` o
       ``target/govpay-portal-api.war``.

La build genera i client delle API Pendenze e Stampe dalle specifiche
OpenAPI, esegue i test e l'analisi OWASP Dependency-Check delle dipendenze;
``-Dowasp.phase=none`` esclude l'analisi OWASP, per esempio in sviluppo.

Driver JDBC
-----------

I driver JDBC **non sono inclusi** negli artefatti e vanno forniti a runtime:
per il jar in una directory indicata all'avvio, per il war nella directory
``lib`` dell'application server, dove si trovano già se vi è installato GovPay.

.. list-table::
   :header-rows: 1
   :widths: 25 75

   * - Database
     - Driver
   * - PostgreSQL
     - `postgresql-42.7.15.jar <https://repo1.maven.org/maven2/org/postgresql/postgresql/42.7.15/postgresql-42.7.15.jar>`_
   * - MySQL
     - `mysql-connector-j-26.10.0.jar <https://repo1.maven.org/maven2/com/mysql/mysql-connector-j/26.10.0/mysql-connector-j-26.10.0.jar>`_
   * - Oracle
     - `ojdbc11-23.26.4.0.0.jar <https://repo1.maven.org/maven2/com/oracle/database/jdbc/ojdbc11/23.26.4.0.0/ojdbc11-23.26.4.0.0.jar>`_
   * - SQL Server
     - `mssql-jdbc-13.6.3.jre11.jar <https://repo1.maven.org/maven2/com/microsoft/sqlserver/mssql-jdbc/13.6.3.jre11/mssql-jdbc-13.6.3.jre11.jar>`_
   * - H2
     - `h2-2.5.252.jar <https://repo1.maven.org/maven2/com/h2database/h2/2.5.252/h2-2.5.252.jar>`_

Jar standalone
--------------

Il jar usa ``PropertiesLauncher``: la proprietà ``loader.path`` indica la
directory dei driver JDBC. Le altre proprietà, descritte in
:ref:`componenti_portal_configurazione`, si passano da riga di comando o in un
file ``application.properties``. Configurazione minima per PostgreSQL, con
GovPay e govpay-stampe-api sulla stessa macchina:

.. code-block:: bash

   java -Dloader.path=./jdbc-drivers \
        -Dspring.datasource.url=jdbc:postgresql://localhost:5432/govpay \
        -Dspring.datasource.username=govpay \
        -Dspring.datasource.password=<password> \
        -Dgovpay.pendenze.base-url=http://localhost:8080/govpay-api-pendenze/rs/basic/v2 \
        -Dgovpay.pendenze.username=<utente> \
        -Dgovpay.pendenze.password=<password> \
        -Dgovpay.stampe.base-url=http://localhost:10003 \
        -jar govpay-portal-api-<versione>.jar

Il servizio risponde sulla porta ``8080`` e gli endpoint actuator sulla porta
dedicata ``9090``. Se sulla macchina c'è già un Tomcat in ascolto sulla
``8080``, per esempio quello di GovPay, indicare un'altra porta con
``-Dserver.port``.

Il servizio è pronto quando l'health check risponde ``UP``:

.. code-block:: bash

   curl http://localhost:9090/actuator/health

Servizio systemd
----------------

Per eseguire il jar come servizio di sistema si usa la seguente disposizione:

.. list-table::
   :header-rows: 1
   :widths: 45 55

   * - Percorso
     - Contenuto
   * - ``/opt/govpay-portal/govpay-portal-api.jar``
     - Il jar della release, rinominato senza versione.
   * - ``/opt/govpay-portal/jdbc-drivers/``
     - Il driver JDBC del database.
   * - ``/etc/govpay-portal/application.properties``
     - La configurazione (:ref:`componenti_portal_configurazione`), leggibile
       solo dall'utente del servizio perché contiene le password del database
       e dell'applicazione GovPay.

Il servizio gira con l'utente di sistema ``govpay``:

.. code-block:: bash

   sudo useradd --system --home-dir /opt/govpay-portal --shell /usr/sbin/nologin govpay
   sudo chown -R root:govpay /opt/govpay-portal /etc/govpay-portal
   sudo chmod 640 /etc/govpay-portal/application.properties

Esempio di ``/etc/govpay-portal/application.properties`` per PostgreSQL:

.. code-block:: properties

   spring.datasource.url=jdbc:postgresql://localhost:5432/govpay
   spring.datasource.username=govpay
   spring.datasource.password=<password>
   spring.jpa.mapping-resources=META-INF/orm-postgres.xml

   govpay.pendenze.base-url=http://govpay.example.org:8080/govpay-api-pendenze/rs/basic/v2
   govpay.pendenze.username=<utente>
   govpay.pendenze.password=<password>
   govpay.stampe.base-url=http://stampe.example.org:10003

Unit ``/etc/systemd/system/govpay-portal.service``:

.. code-block:: ini

   [Unit]
   Description=GovPay - Portale dei pagamenti (govpay-portal-api)
   After=network-online.target
   Wants=network-online.target

   [Service]
   Type=simple
   User=govpay
   Group=govpay
   WorkingDirectory=/opt/govpay-portal
   Environment="JAVA_OPTS=-XX:MaxRAMPercentage=80"
   ExecStart=/usr/bin/java $JAVA_OPTS \
       -Dloader.path=/opt/govpay-portal/jdbc-drivers \
       -jar /opt/govpay-portal/govpay-portal-api.jar \
       --spring.config.additional-location=optional:file:/etc/govpay-portal/
   SuccessExitStatus=143
   Restart=on-failure
   RestartSec=10

   [Install]
   WantedBy=multi-user.target

``--spring.config.additional-location`` aggiunge il file di
``/etc/govpay-portal/`` alla configurazione inclusa nel jar, sovrascrivendone
le proprietà. Se il database è sulla stessa macchina, aggiungere il suo
servizio a ``After=`` (per esempio ``postgresql.service``).

Attivazione, avvio e controllo:

.. code-block:: bash

   sudo systemctl daemon-reload
   sudo systemctl enable --now govpay-portal
   systemctl status govpay-portal
   journalctl -u govpay-portal -f

Senza ``logging.file.name`` il log va sullo standard output e quindi nel
journal di sistema.

.. warning::

   Le porte ``8080`` e ``9090`` non devono essere raggiungibili dall'esterno:
   la prima solo dal reverse proxy che autentica gli utenti, la seconda, che
   non ha autenticazione, solo dal sistema di monitoraggio.

War su application server
-------------------------

Il war usa il datasource dell'application server, indicato con la proprietà
``spring.datasource.jndi-name``. Su Apache Tomcat 11, dove è installato GovPay,
può usare lo stesso datasource globale ``it.govpay.datasource`` che
l'installazione di GovPay definisce in ``conf/server.xml``
(:ref:`inst_dispiegamento`).

1. Creare il file di contesto
   ``<TOMCAT_HOME>/conf/Catalina/localhost/govpay-portal-api.xml``, che
   collega il datasource globale, indica la directory della configurazione e
   imposta l'attributo SameSite del cookie di sessione:

   .. code-block:: xml

      <Context>
          <ResourceLink global="it.govpay.datasource" name="it.govpay.datasource"
                        type="javax.sql.DataSource"/>
          <Environment name="spring.config.additional-location"
                       value="optional:file:/etc/govpay-portal/"
                       type="java.lang.String"/>
          <CookieProcessor sameSiteCookies="lax"/>
      </Context>

2. Creare ``/etc/govpay-portal/application.properties`` con il datasource
   JNDI, il mapping del database e le URL dei servizi chiamati:

   .. code-block:: properties

      spring.datasource.jndi-name=java:comp/env/it.govpay.datasource
      spring.jpa.mapping-resources=META-INF/orm-postgres.xml
      management.server.port=

      govpay.pendenze.base-url=http://localhost:8080/govpay-api-pendenze/rs/basic/v2
      govpay.pendenze.username=<utente>
      govpay.pendenze.password=<password>
      govpay.stampe.base-url=http://localhost:8080/govpay-stampe-api

   ``management.server.port`` vuota porta gli endpoint actuator sotto il
   contesto del war: la porta dedicata ``9090`` richiede il server embedded
   del jar.

3. Copiare il war in ``<TOMCAT_HOME>/webapps/govpay-portal-api.war``. Il nome
   del file determina il contesto: il servizio risponde su
   ``http://<host>:<porta>/govpay-portal-api``, che è la URL verso cui il
   reverse proxy inoltra le richieste del portale.

4. Verificare l'avvio:

   .. code-block:: bash

      curl http://localhost:8080/govpay-portal-api/actuator/health

Con il war la porta è quella di Tomcat: ``server.port`` e le proprietà del pool
``spring.datasource.hikari.*`` non si applicano, perché il pool è quello del
datasource dell'application server, da cui dipende anche l'isolamento delle
transazioni. Le richieste autenticate richiedono comunque un reverse proxy
davanti a Tomcat che inoltri gli header ``X-SPID-*``.

Più nodi
--------

Il servizio non ha stato proprio oltre alla sessione HTTP: più istanze possono
leggere lo stesso database, dietro lo stesso reverse proxy.

- Le sessioni sono tenute in memoria dal singolo nodo. Il reverse proxy deve
  mantenere l'affinità di sessione sul cookie ``JSESSIONID``: una richiesta
  anonima con la sessione di un altro nodo è rifiutata con ``403``.
- Assegnare a ogni nodo un identificativo diverso con
  ``govpay.portal.cluster-id`` (variabile ``CLUSTER_ID``): è registrato negli
  eventi del Giornale degli Eventi.
- I livelli di log cambiati dalla console raggiungono tutti i nodi entro
  l'intervallo di refresh (:ref:`componenti_portal_configurazione`).
- Con ``govpay.client.cache.enabled=true`` ogni nodo legge i connettori solo
  all'avvio: una modifica al connettore del Giornale degli Eventi richiede il
  riavvio dei nodi.
