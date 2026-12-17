.. _componenti_iban_dispiegamento:

Dispiegamento
=============

Il batch è distribuito come jar eseguibile, da avviare direttamente o come
servizio di sistema, e come immagine Docker, descritta in
:ref:`componenti_iban_docker`. Si può anche compilare come war da installare
su application server.

Requisiti:

- JDK 21;
- il database di GovPay già installato, con le tabelle descritte in
  `Schema del database`_;
- per i report su file, una directory esistente e scrivibile dall'utente del
  processo.

Artefatti
---------

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Origine
     - Dove si trova
   * - Release
     - Allegati alla `release GitHub
       <https://github.com/link-it/govpay-iban-batch/releases>`_ come
       ``govpay-iban-batch-<versione>.jar`` e ``sql.zip``. Il war non è
       allegato.
   * - Sviluppo (versione SNAPSHOT)
     - Nell'immagine ``linkitaly/govpay-iban-batch-dev:<versione>``, in
       ``/opt/govpay-iban/govpay-iban-batch.jar``.
   * - Qualsiasi build
     - Artifact ``govpay-iban-batch`` della run di GitHub Actions, con il jar
       e ``sql.zip``.
   * - Build locale
     - ``mvn clean install -P jar`` oppure ``-P war`` (JDK 21, Maven 3.8.1 o
       successivo), in ``target/govpay-iban-batch.jar`` o
       ``target/govpay-iban-batch.war``. ``mvn clean install -Pjar,dist``
       produce anche ``target/sql.zip``; ``-Dowasp.phase=none`` esclude
       l'analisi OWASP delle dipendenze.

Driver JDBC
-----------

I driver JDBC **non sono inclusi** né nel jar né nel war e vanno forniti a
runtime: per il jar in una directory indicata all'avvio, per il war nella
directory ``lib`` dell'application server, dove si trovano già se vi è
installato GovPay. Le versioni sono quelle gestite da ``govpay-bom``:

.. list-table::
   :header-rows: 1
   :widths: 25 75

   * - Database
     - Driver
   * - PostgreSQL
     - `postgresql-42.7.15.jar <https://repo1.maven.org/maven2/org/postgresql/postgresql/42.7.15/postgresql-42.7.15.jar>`_
   * - MySQL / MariaDB
     - `mysql-connector-j-26.10.0.jar <https://repo1.maven.org/maven2/com/mysql/mysql-connector-j/26.10.0/mysql-connector-j-26.10.0.jar>`_
   * - Oracle
     - `ojdbc11-23.26.4.0.0.jar <https://repo1.maven.org/maven2/com/oracle/database/jdbc/ojdbc11/23.26.4.0.0/ojdbc11-23.26.4.0.0.jar>`_
   * - SQL Server
     - `mssql-jdbc-13.6.3.jre11.jar <https://repo1.maven.org/maven2/com/microsoft/sqlserver/mssql-jdbc/13.6.3.jre11/mssql-jdbc-13.6.3.jre11.jar>`_

Schema del database
-------------------

Prima del primo avvio, nel database di GovPay devono esistere:

- le tabelle dei metadati Spring Batch (``batch_job_*``, ``batch_step_*``),
  create dallo script ``sql/spring-batch/schema-<database>.sql`` di
  ``sql.zip``. L'immagine Docker può crearle all'avvio
  (:ref:`componenti_iban_docker`);
- le tabelle ``pagopa_iban_cache`` e ``pagopa_ec_cache``, con le sequence
  ``seq_pagopa_iban_cache`` e ``seq_pagopa_ec_cache``.

Lo script SQL completo del rilascio di GovPay (asset
``govpay-sql-<versione>.zip``, :ref:`inst_container`) contiene già entrambe.

Gli script in ``sql/cleanup/`` di ``sql.zip`` cancellano i metadati delle
esecuzioni vecchie e vanno pianificati periodicamente.

Jar standalone
--------------

Il jar usa ``PropertiesLauncher``: la proprietà ``loader.path`` indica la
directory dei driver JDBC. Le altre proprietà, descritte in
:ref:`componenti_iban_configurazione`, si passano da riga di comando o in un
file ``application.properties``. Configurazione minima per PostgreSQL, con lo
scheduler interno:

.. code-block:: bash

   java -Dloader.path=./jdbc-drivers \
        -Dspring.datasource.url=jdbc:postgresql://localhost:5432/govpay \
        -Dspring.datasource.username=govpay \
        -Dspring.datasource.password=<password> \
        -Dgovpay.report.dir=/var/govpay-iban/report \
        -jar govpay-iban-batch-<versione>.jar

Il processo resta attivo, esegue il job subito dopo l'avvio e poi ogni 2 ore,
ed espone API REST e actuator sulla porta ``8080``. È pronto quando l'health
check risponde ``UP``:

.. code-block:: bash

   curl http://localhost:8080/actuator/health

Per un'esecuzione singola, pianificata da un cron esterno, si aggiunge
``--spring.profiles.active=cron``: il job viene eseguito una volta e il
processo termina (:ref:`componenti_iban_esecuzione`).

Servizio systemd
----------------

Per eseguire il jar come servizio di sistema si usa la seguente disposizione:

.. list-table::
   :header-rows: 1
   :widths: 45 55

   * - Percorso
     - Contenuto
   * - ``/opt/govpay-iban/govpay-iban-batch.jar``
     - Il jar della release, rinominato senza versione.
   * - ``/opt/govpay-iban/jdbc-drivers/``
     - Il driver JDBC del database.
   * - ``/etc/govpay-iban/application.properties``
     - La configurazione (:ref:`componenti_iban_configurazione`), leggibile
       solo dall'utente del servizio perché contiene la password del database.
   * - ``/var/govpay-iban/report/``
     - I report CSV, scrivibile dall'utente del servizio.

Il servizio gira con l'utente di sistema ``govpay``:

.. code-block:: bash

   sudo useradd --system --home-dir /opt/govpay-iban --shell /usr/sbin/nologin govpay
   sudo mkdir -p /var/govpay-iban/report
   sudo chown -R root:govpay /opt/govpay-iban /etc/govpay-iban
   sudo chmod 640 /etc/govpay-iban/application.properties
   sudo chown govpay:govpay /var/govpay-iban/report

Se l'utente ``govpay`` esiste già, per esempio perché sulla stessa macchina
gira il GDE, il comando ``useradd`` va saltato.

Esempio di ``/etc/govpay-iban/application.properties`` per PostgreSQL:

.. code-block:: properties

   server.port=10008
   spring.datasource.url=jdbc:postgresql://localhost:5432/govpay
   spring.datasource.username=govpay
   spring.datasource.password=<password>
   govpay.report.dir=/var/govpay-iban/report

La porta ``10008`` è quella della URL ``http://localhost:10008/api/batch``
proposta dall'installer di GovPay per il batch (:ref:`inst_componenti_aggiuntivi`);
senza ``server.port`` il jar ascolta sulla ``8080``.

Unit ``/etc/systemd/system/govpay-iban.service``:

.. code-block:: ini

   [Unit]
   Description=GovPay - Verifica IBAN ed Enti Creditori (govpay-iban-batch)
   After=network-online.target govpay-gde.service
   Wants=network-online.target

   [Service]
   Type=simple
   User=govpay
   Group=govpay
   WorkingDirectory=/opt/govpay-iban
   Environment="JAVA_OPTS=-XX:MaxRAMPercentage=80"
   ExecStart=/usr/bin/java $JAVA_OPTS \
       -Dloader.path=/opt/govpay-iban/jdbc-drivers \
       -jar /opt/govpay-iban/govpay-iban-batch.jar \
       --spring.config.additional-location=optional:file:/etc/govpay-iban/
   SuccessExitStatus=143
   Restart=on-failure
   RestartSec=10

   [Install]
   WantedBy=multi-user.target

``--spring.config.additional-location`` aggiunge il file di
``/etc/govpay-iban/`` alla configurazione inclusa nel jar, sovrascrivendone le
proprietà.

Il batch scrive i propri eventi sul Giornale degli Eventi e la prima
esecuzione parte subito dopo l'avvio: ``After=govpay-gde.service`` fa partire
il batch dopo il GDE, se questo è installato sulla stessa macchina come
servizio ``govpay-gde`` (:ref:`componenti_gde_dispiegamento`), così gli
eventi del primo ciclo non vanno persi. Se il GDE non è sulla stessa macchina
la voce non ha effetto. Allo stesso modo, se il database è sulla stessa
macchina, aggiungere il suo servizio a ``After=`` (per esempio
``postgresql.service``).

Attivazione, avvio e controllo:

.. code-block:: bash

   sudo systemctl daemon-reload
   sudo systemctl enable --now govpay-iban
   systemctl status govpay-iban
   journalctl -u govpay-iban -f

Senza ``logging.file.name`` il log va sullo standard output e quindi nel
journal di sistema.

.. warning::

   Il servizio non applica autenticazione: la porta del batch non deve essere
   raggiungibile dall'esterno, per esempio limitandola con il firewall ai soli
   host di GovPay e dei componenti che lo invocano.

Più nodi
--------

Il batch può girare su più nodi collegati allo stesso database: i metadati
Spring Batch impediscono che ``ibanCheckJob`` parta su un nodo mentre è in
esecuzione su un altro. Ogni nodo deve avere un identificativo
(``govpay.batch.cluster-id``) diverso, altrimenti un'esecuzione in corso
altrove è attribuita al nodo corrente e log, API e metriche non indicano il
nodo reale.

Se la proprietà non è impostata, il valore è il nome dell'host: la variabile
d'ambiente ``HOSTNAME`` se è passata alla JVM, altrimenti il nome restituito
dal sistema operativo, e solo se nessuno dei due è disponibile
``GovPay-Batch``, uguale su tutti i nodi. Sulle macchine con un nome host
distinto non serve configurare nulla; altrimenti va impostato un valore per
nodo, nel file di configurazione o da riga di comando:

.. code-block:: properties

   govpay.batch.cluster-id=iban-batch-nodo1

Nel container il valore è impostato dall'entrypoint
(:ref:`componenti_iban_docker`). Il comportamento delle esecuzioni tra nodi è
descritto in :ref:`componenti_iban_esecuzione`.

War su application server
-------------------------

Il war si produce con ``mvn clean install -P war``
(``target/govpay-iban-batch.war``) e richiede un application server Jakarta
EE 11 (Servlet 6.1), per esempio Apache Tomcat 11. Usa il datasource
dell'application server, indicato con la proprietà
``spring.datasource.jndi-name``: su Tomcat, dove è installato GovPay, può
usare lo stesso datasource globale ``it.govpay.datasource`` che
l'installazione di GovPay definisce in ``conf/server.xml``
(:ref:`inst_dispiegamento`).

1. Creare il file di contesto
   ``<TOMCAT_HOME>/conf/Catalina/localhost/govpay-iban-batch.xml``, che
   collega il datasource globale e indica la directory della configurazione:

   .. code-block:: xml

      <Context>
          <ResourceLink global="it.govpay.datasource" name="it.govpay.datasource"
                        type="javax.sql.DataSource"/>
          <Environment name="spring.config.additional-location"
                       value="optional:file:/etc/govpay-iban/"
                       type="java.lang.String"/>
      </Context>

2. Creare ``/etc/govpay-iban/application.properties`` con il datasource JNDI
   e la directory dei report:

   .. code-block:: properties

      spring.datasource.jndi-name=java:comp/env/it.govpay.datasource
      govpay.report.dir=/var/govpay-iban/report

   La directory dei report deve essere scrivibile dall'utente di Tomcat.

3. Copiare il war in ``<TOMCAT_HOME>/webapps/govpay-iban-batch.war``. Il nome
   del file determina il contesto: API REST e actuator rispondono sotto
   ``http://<host>:<porta>/govpay-iban-batch``, quindi la URL dell'API del
   batch è ``http://<host>:<porta>/govpay-iban-batch/api/batch``.

4. Verificare l'avvio:

   .. code-block:: bash

      curl http://localhost:8080/govpay-iban-batch/actuator/health

Il batch gira con lo scheduler interno. Con il war la porta è quella di
Tomcat: ``server.port`` e le proprietà del pool
``spring.datasource.hikari.*`` non si applicano, perché il pool è quello del
datasource dell'application server; l'isolamento delle transazioni è quello
del datasource.

Il cluster-id predefinito è il nome dell'host, condiviso con gli altri batch
installati sullo stesso server: va bene, perché ogni batch ha i propri job, ma
tra server diversi i nomi devono essere distinti (`Più nodi`_).
