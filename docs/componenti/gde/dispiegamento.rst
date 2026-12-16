.. _componenti_gde_dispiegamento:

Dispiegamento
=============

Il GDE è distribuito in tre forme: un jar eseguibile, da avviare direttamente
o come servizio di sistema, un war da installare su application server e
un'immagine Docker, descritta in :ref:`componenti_gde_docker`.

Requisiti:

- JDK 21;
- il database di GovPay già installato, con la tabella ``eventi``: il GDE non
  crea lo schema.

Artefatti
---------

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Origine
     - Dove si trova
   * - Release
     - Allegati alla `release GitHub
       <https://github.com/link-it/govpay-gde-api/releases>`_ come
       ``govpay-gde-api-<versione>.jar`` e ``govpay-gde-api-<versione>.war``.
   * - Sviluppo (versione SNAPSHOT)
     - Nell'immagine ``linkitaly/govpay-gde-api-dev:<versione>``, in
       ``/opt/govpay-gde/dist/govpay-gde-api.war``.
   * - Qualsiasi build
     - Artifact ``govpay-gde-api`` della run di GitHub Actions (conservato
       90 giorni).
   * - Build locale
     - ``mvn clean install -P jar`` oppure ``-P war`` (JDK 21, Maven 3.8.1 o
       successivo), in ``target/govpay-gde-api.jar`` o
       ``target/govpay-gde-api.war``.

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

Jar standalone
--------------

Il jar usa ``PropertiesLauncher``: la proprietà ``loader.path`` indica la
directory dei driver JDBC. Le altre proprietà, descritte in
:ref:`componenti_gde_configurazione`, si passano da riga di comando o in un file
``application.properties``. Configurazione minima per PostgreSQL:

.. code-block:: bash

   java -Dloader.path=./jdbc-drivers \
        -Dserver.port=10002 \
        -Dspring.datasource.url=jdbc:postgresql://localhost:5432/govpay \
        -Dspring.datasource.username=govpay \
        -Dspring.datasource.password=<password> \
        -Dspring.jpa.mapping-resources=META-INF/orm-postgres.xml \
        -jar govpay-gde-api-<versione>.jar

Il servizio è pronto quando l'health check risponde ``UP``:

.. code-block:: bash

   curl http://localhost:10002/actuator/health

Servizio systemd
----------------

Per eseguire il jar come servizio di sistema si usa la seguente disposizione:

.. list-table::
   :header-rows: 1
   :widths: 45 55

   * - Percorso
     - Contenuto
   * - ``/opt/govpay-gde/govpay-gde-api.jar``
     - Il jar della release, rinominato senza versione.
   * - ``/opt/govpay-gde/jdbc-drivers/``
     - Il driver JDBC del database.
   * - ``/etc/govpay-gde/application.properties``
     - La configurazione (:ref:`componenti_gde_configurazione`), leggibile solo
       dall'utente del servizio perché contiene la password del database.

Il servizio gira con l'utente di sistema ``govpay``:

.. code-block:: bash

   sudo useradd --system --home-dir /opt/govpay-gde --shell /usr/sbin/nologin govpay
   sudo chown -R root:govpay /opt/govpay-gde /etc/govpay-gde
   sudo chmod 640 /etc/govpay-gde/application.properties

Esempio di ``/etc/govpay-gde/application.properties`` per PostgreSQL:

.. code-block:: properties

   server.port=10002
   spring.datasource.url=jdbc:postgresql://localhost:5432/govpay
   spring.datasource.username=govpay
   spring.datasource.password=<password>
   spring.jpa.mapping-resources=META-INF/orm-postgres.xml

Unit ``/etc/systemd/system/govpay-gde.service``:

.. code-block:: ini

   [Unit]
   Description=GovPay - Giornale degli Eventi (govpay-gde-api)
   After=network-online.target
   Wants=network-online.target

   [Service]
   Type=simple
   User=govpay
   Group=govpay
   WorkingDirectory=/opt/govpay-gde
   Environment="JAVA_OPTS=-XX:MaxRAMPercentage=80"
   ExecStart=/usr/bin/java $JAVA_OPTS \
       -Dloader.path=/opt/govpay-gde/jdbc-drivers \
       -jar /opt/govpay-gde/govpay-gde-api.jar \
       --spring.config.additional-location=optional:file:/etc/govpay-gde/
   SuccessExitStatus=143
   Restart=on-failure
   RestartSec=10

   [Install]
   WantedBy=multi-user.target

``--spring.config.additional-location`` aggiunge il file di
``/etc/govpay-gde/`` alla configurazione inclusa nel jar, sovrascrivendone le
proprietà. Se il database è sulla stessa macchina, aggiungere il suo servizio a
``After=`` (per esempio ``postgresql.service``).

Attivazione, avvio e controllo:

.. code-block:: bash

   sudo systemctl daemon-reload
   sudo systemctl enable --now govpay-gde
   systemctl status govpay-gde
   journalctl -u govpay-gde -f

Senza ``logging.file.name`` il log va sullo standard output e quindi nel
journal di sistema.

.. warning::

   Il servizio non applica autenticazione: la porta del GDE non deve essere
   raggiungibile dall'esterno, per esempio limitandola con il firewall ai soli
   host dei componenti GovPay.

War su application server
-------------------------

Il war usa il datasource dell'application server, indicato con la proprietà
``spring.datasource.jndiName``. Su Apache Tomcat 11, dove è installato GovPay,
può usare lo stesso datasource globale ``it.govpay.datasource`` che
l'installazione di GovPay definisce in ``conf/server.xml``
(:ref:`inst_dispiegamento`).

1. Creare il file di contesto
   ``<TOMCAT_HOME>/conf/Catalina/localhost/govpay-gde-api.xml``, che collega
   il datasource globale e indica la directory della configurazione:

   .. code-block:: xml

      <Context>
          <ResourceLink global="it.govpay.datasource" name="it.govpay.datasource"
                        type="javax.sql.DataSource"/>
          <Environment name="spring.config.additional-location"
                       value="optional:file:/etc/govpay-gde/"
                       type="java.lang.String"/>
      </Context>

2. Creare ``/etc/govpay-gde/application.properties`` con il datasource JNDI e
   il mapping del database:

   .. code-block:: properties

      spring.datasource.jndiName=java:comp/env/it.govpay.datasource
      spring.jpa.mapping-resources=META-INF/orm-postgres.xml

3. Copiare il war in ``<TOMCAT_HOME>/webapps/govpay-gde-api.war``. Il nome del
   file determina il contesto: il servizio risponde su
   ``http://<host>:<porta>/govpay-gde-api``, che è anche la URL da indicare
   nel connettore del Giornale degli Eventi in GovPay.

4. Verificare l'avvio:

   .. code-block:: bash

      curl http://localhost:8080/govpay-gde-api/actuator/health

Con il war la porta è quella di Tomcat: ``server.port`` e le proprietà del pool
``spring.datasource.hikari.*`` non si applicano, perché il pool è quello del
datasource dell'application server.
