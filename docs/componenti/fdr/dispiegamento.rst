.. _componenti_fdr_dispiegamento:

Dispiegamento
=============

Il batch è distribuito come jar eseguibile, da avviare direttamente o come
servizio di sistema, e come immagine Docker, descritta in
:ref:`componenti_fdr_docker`. Il war per application server si produce solo
con una build locale.

Requisiti:

- JDK 21;
- il database di GovPay già installato: il batch non crea lo schema di GovPay;
- le tabelle Spring Batch e la tabella ``fr_temp`` nel database di GovPay
  (`Schema del database`_);
- il connettore FR dell'intermediario configurato in GovPay
  (:ref:`componenti_fdr`).

Artefatti
---------

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Origine
     - Dove si trova
   * - Release
     - Allegati alla `release GitHub
       <https://github.com/link-it/govpay-fdr-batch/releases>`_ come
       ``govpay-fdr-batch-<versione>.jar`` e ``sql.zip``. Il war non è
       allegato alle release.
   * - Sviluppo (versione SNAPSHOT)
     - Nell'immagine ``linkitaly/govpay-fdr-batch-dev:<versione>``, in
       ``/opt/govpay-fdr/govpay-fdr-batch.jar``.
   * - Qualsiasi build
     - Artifact ``govpay-fdr-batch`` della run di GitHub Actions, con
       ``govpay-fdr-batch.jar`` e ``sql.zip``.
   * - Build locale
     - ``mvn clean install -P jar`` oppure ``-P war`` (JDK 21, Maven 3.8.1 o
       successivo), in ``target/govpay-fdr-batch.jar`` o
       ``target/govpay-fdr-batch.war``. Con ``mvn clean install -Pjar,dist``
       si produce anche ``target/sql.zip``.

``sql.zip`` contiene lo schema Spring Batch per ogni database, gli script
della tabella ``fr_temp`` e gli script di svecchiamento dei metadati Spring
Batch.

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

Schema del database
-------------------

Prima del primo avvio, nel database di GovPay devono esistere:

- le tabelle dei metadati Spring Batch (``batch_job_*``, ``batch_step_*``):
  script ``sql/spring-batch/schema-<database>.sql`` di ``sql.zip``;
- la tabella di appoggio ``fr_temp``: script ``sql/<database>/create.sql`` di
  ``sql.zip``, con ``<database>`` tra ``postgresql``, ``mysql``, ``oracle``,
  ``sqlserver`` e ``hsqldb``.

Lo script di installazione del rilascio GovPay, descritto in
:ref:`inst_container`, contiene già le tabelle dei componenti e quelle di
Spring Batch. Con l'immagine Docker e ``GOVPAY_FDR_POP_DB_SKIP=FALSE`` le due
tabelle si creano all'avvio, ciascuna solo se manca
(:ref:`componenti_fdr_docker`).

Altri script di ``sql.zip``:

.. list-table::
   :header-rows: 1
   :widths: 35 65

   * - Script
     - Contenuto
   * - ``sql/<database>/add-indexes.sql``
     - Aggiunge alle tabelle di GovPay (``fr``, ``pagamenti``,
       ``rendicontazioni``, ``domini``) gli indici usati dalle query del
       batch.
   * - ``sql/<database>/drop.sql``, ``delete.sql``
     - Rimuovono o svuotano ``fr_temp``.
   * - ``sql/cleanup/``
     - Cancellano i metadati delle esecuzioni vecchie: vanno pianificati
       periodicamente.

Jar standalone
--------------

Il jar usa ``PropertiesLauncher``: la proprietà ``loader.path`` indica la
directory dei driver JDBC. Le altre proprietà, descritte in
:ref:`componenti_fdr_configurazione`, si passano da riga di comando o in un
file ``application.properties``. Configurazione minima per PostgreSQL, con lo
scheduler interno:

.. code-block:: bash

   java -Dloader.path=./jdbc-drivers \
        -Dserver.port=10005 \
        -Dspring.datasource.url=jdbc:postgresql://localhost:5432/govpay \
        -Dspring.datasource.username=govpay \
        -Dspring.datasource.password=<password> \
        -jar govpay-fdr-batch-<versione>.jar

Senza ``server.port`` il batch risponde sulla porta ``8080``; ``10005`` è la
porta della Base URL proposta dall'installer di GovPay
(:ref:`componenti_fdr`). Con lo scheduler interno il job parte subito dopo
l'avvio. Il servizio è pronto quando l'health check risponde ``UP``:

.. code-block:: bash

   curl http://localhost:10005/actuator/health

Per eseguire il job una sola volta e terminare, lasciando la pianificazione a
un cron esterno, si aggiunge il profilo ``cron``
(:ref:`componenti_fdr_esecuzione`):

.. code-block:: bash

   java -Dloader.path=./jdbc-drivers \
        -Dspring.datasource.url=jdbc:postgresql://localhost:5432/govpay \
        -Dspring.datasource.username=govpay \
        -Dspring.datasource.password=<password> \
        -jar govpay-fdr-batch-<versione>.jar --spring.profiles.active=cron

Servizio systemd
----------------

Per eseguire il jar come servizio di sistema, con lo scheduler interno, si usa
la seguente disposizione:

.. list-table::
   :header-rows: 1
   :widths: 45 55

   * - Percorso
     - Contenuto
   * - ``/opt/govpay-fdr/govpay-fdr-batch.jar``
     - Il jar della release, rinominato senza versione.
   * - ``/opt/govpay-fdr/jdbc-drivers/``
     - Il driver JDBC del database.
   * - ``/etc/govpay-fdr/application.properties``
     - La configurazione (:ref:`componenti_fdr_configurazione`), leggibile solo
       dall'utente del servizio perché contiene la password del database.

Il servizio gira con l'utente di sistema ``govpay``, lo stesso del GDE se è
installato sulla stessa macchina:

.. code-block:: bash

   sudo useradd --system --home-dir /opt/govpay-fdr --shell /usr/sbin/nologin govpay
   sudo chown -R root:govpay /opt/govpay-fdr /etc/govpay-fdr
   sudo chmod 640 /etc/govpay-fdr/application.properties

Se l'utente esiste già, ``useradd`` va saltato.

Esempio di ``/etc/govpay-fdr/application.properties`` per PostgreSQL:

.. code-block:: properties

   server.port=10005
   spring.datasource.url=jdbc:postgresql://localhost:5432/govpay
   spring.datasource.username=govpay
   spring.datasource.password=<password>

Unit ``/etc/systemd/system/govpay-fdr.service``:

.. code-block:: ini

   [Unit]
   Description=GovPay - Acquisizione dei Flussi di Rendicontazione (govpay-fdr-batch)
   After=network-online.target govpay-gde.service
   Wants=network-online.target

   [Service]
   Type=simple
   User=govpay
   Group=govpay
   WorkingDirectory=/opt/govpay-fdr
   Environment="JAVA_OPTS=-XX:MaxRAMPercentage=80"
   ExecStart=/usr/bin/java $JAVA_OPTS \
       -Dloader.path=/opt/govpay-fdr/jdbc-drivers \
       -jar /opt/govpay-fdr/govpay-fdr-batch.jar \
       --spring.config.additional-location=optional:file:/etc/govpay-fdr/
   SuccessExitStatus=143
   Restart=on-failure
   RestartSec=10

   [Install]
   WantedBy=multi-user.target

Il batch scrive i propri eventi sul Giornale degli Eventi: ``After=`` con
``govpay-gde.service`` fa partire il batch dopo il GDE, se è installato come
servizio sulla stessa macchina (:ref:`componenti_gde_dispiegamento`), così gli
eventi della prima esecuzione, che parte subito dopo l'avvio, non vanno persi.
Se il GDE non c'è o è su un'altra macchina la dipendenza non ha effetto. Se il
database è sulla stessa macchina, aggiungere anche il suo servizio a
``After=`` (per esempio ``postgresql.service``).

``--spring.config.additional-location`` aggiunge il file di
``/etc/govpay-fdr/`` alla configurazione inclusa nel jar, sovrascrivendone le
proprietà.

Con l'acquisizione da file system (:ref:`componenti_fdr_esecuzione`) l'utente
``govpay`` deve poter scrivere nella directory dei flussi, perché il batch
rinomina i file presi in carico e crea le directory ``processed`` ed ``error``.
Per esempio, con ``govpay.fdr.input.dir=/var/govpay/fdr/input``:

.. code-block:: bash

   sudo install -d -o govpay -g govpay -m 750 /var/govpay/fdr/input

Se ``govpay.fdr.input.processed-dir`` o ``govpay.fdr.input.error-dir`` puntano
altrove, anche quelle directory, o la directory che le conterrà, devono essere
scrivibili dall'utente ``govpay``.

Attivazione, avvio e controllo:

.. code-block:: bash

   sudo systemctl daemon-reload
   sudo systemctl enable --now govpay-fdr
   systemctl status govpay-fdr
   journalctl -u govpay-fdr -f

Senza ``logging.file.name`` il log va sullo standard output e quindi nel
journal di sistema.

.. warning::

   L'API REST e gli endpoint actuator non applicano autenticazione: la porta
   del batch deve essere raggiungibile solo dal core GovPay e dalla rete di
   monitoraggio, per esempio limitandola con il firewall.

Più nodi
--------

Il batch può girare su più nodi collegati allo stesso database: i metadati
Spring Batch impediscono che ``fdrAcquisitionJob`` parta su un nodo mentre è
in esecuzione su un altro. Ogni nodo deve avere un
``govpay.batch.cluster-id`` diverso, valido come parte del nome di un file.
Se la proprietà non è impostata vale il nome dell'host, quindi sulle macchine
con nomi host distinti non serve configurare nulla. Dettagli in
:ref:`componenti_fdr_esecuzione`.

War su application server
-------------------------

Il war si produce con ``mvn clean install -P war``
(``target/govpay-fdr-batch.war``): non è allegato alle release né incluso
nell'immagine Docker. Richiede un application server Jakarta EE 11
(Servlet 6.1), per esempio Apache Tomcat 11, e gira con lo scheduler interno.

Il war usa il datasource dell'application server, indicato con la proprietà
``spring.datasource.jndi-name``. Su Tomcat 11, dove è installato GovPay, può
usare lo stesso datasource globale ``it.govpay.datasource`` che
l'installazione di GovPay definisce in ``conf/server.xml``
(:ref:`inst_dispiegamento`).

1. Creare il file di contesto
   ``<TOMCAT_HOME>/conf/Catalina/localhost/govpay-fdr-batch.xml``, che collega
   il datasource globale e indica la directory della configurazione:

   .. code-block:: xml

      <Context>
          <ResourceLink global="it.govpay.datasource" name="it.govpay.datasource"
                        type="javax.sql.DataSource"/>
          <Environment name="spring.config.additional-location"
                       value="optional:file:/etc/govpay-fdr/"
                       type="java.lang.String"/>
      </Context>

2. Creare ``/etc/govpay-fdr/application.properties`` con il datasource JNDI:

   .. code-block:: properties

      spring.datasource.jndi-name=java:comp/env/it.govpay.datasource

   Il file deve essere leggibile dall'utente con cui gira Tomcat.

3. Copiare il war in ``<TOMCAT_HOME>/webapps/govpay-fdr-batch.war``. Il nome
   del file determina il contesto: API REST e actuator rispondono sotto
   ``http://<host>:<porta>/govpay-fdr-batch``, quindi la Base URL da indicare
   in GovPay è ``http://<host>:<porta>/govpay-fdr-batch/api/batch``.

4. Verificare l'avvio:

   .. code-block:: bash

      curl http://localhost:8080/govpay-fdr-batch/actuator/health

Con il war la porta è quella di Tomcat: ``server.port`` e le proprietà del pool
``spring.datasource.hikari.*`` non si applicano, perché il pool è quello del
datasource dell'application server, e il profilo ``cron`` non si usa. Il
cluster-id predefinito è il nome dell'host, condiviso con gli altri batch
installati sullo stesso server: va bene, perché ogni batch ha i propri job, ma
tra server diversi i nomi devono essere distinti.
