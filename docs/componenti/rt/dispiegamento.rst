.. _componenti_rt_dispiegamento:

Dispiegamento
=============

Il batch è distribuito come jar eseguibile, da avviare direttamente o come
servizio di sistema, e come immagine Docker, descritta in
:ref:`componenti_rt_docker`. Dai sorgenti si può costruire anche un war da
installare su application server.

Requisiti:

- JDK 21;
- il database di GovPay già installato: il batch non crea lo schema di GovPay;
- le tabelle dei metadati Spring Batch nel database di GovPay (vedi
  `Schema Spring Batch`_);
- il servizio paForNode di GovPay raggiungibile, per la consegna delle
  ricevute.

Artefatti
---------

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Origine
     - Dove si trova
   * - Release
     - Allegati alla `release GitHub
       <https://github.com/link-it/govpay-rt-batch/releases>`_ come
       ``govpay-rt-batch-<versione>.jar``, insieme a ``sql.zip`` con gli
       script SQL.
   * - Sviluppo (versione SNAPSHOT)
     - Nell'immagine ``linkitaly/govpay-rt-batch-dev:<versione>``, in
       ``/opt/govpay-rt/govpay-rt-batch.jar``.
   * - Qualsiasi build
     - Artifact ``govpay-rt-batch`` della run di GitHub Actions, con il jar e
       ``sql.zip``.
   * - Build locale
     - ``mvn clean install -Pjar,dist`` (JDK 21, Maven 3.8.1 o successivo):
       ``target/govpay-rt-batch.jar`` e ``target/sql.zip``. Con
       ``mvn clean install -P war`` si ottiene ``target/govpay-rt-batch.war``.

Il contenuto di ``sql.zip``:

.. list-table::
   :header-rows: 1
   :widths: 35 65

   * - Percorso
     - Contenuto
   * - ``sql/spring-batch/schema-<database>.sql``
     - Schema delle tabelle dei metadati Spring Batch, per ogni database.
   * - ``sql/spring-batch/migration/``
     - Script di migrazione dello schema Spring Batch tra versioni.
   * - ``sql/cleanup/``
     - Script di svecchiamento dei metadati delle esecuzioni.

Driver JDBC
-----------

I driver JDBC **non sono inclusi** nel jar e vanno forniti a runtime, in una
directory indicata all'avvio; per il war si trovano nella directory ``lib``
dell'application server.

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

Schema Spring Batch
-------------------

Prima del primo avvio, nel database di GovPay devono esistere le tabelle dei
metadati Spring Batch: si creano eseguendo lo script
``sql/spring-batch/schema-<database>.sql`` di ``sql.zip``, per esempio su
PostgreSQL:

.. code-block:: bash

   unzip sql.zip
   psql -h localhost -U govpay -d govpay -f sql/spring-batch/schema-postgresql.sql

L'immagine Docker esegue lo script da sola se ``GOVPAY_RT_POP_DB_SKIP=FALSE``
(:ref:`componenti_rt_docker`), solo se le tabelle non esistono già. Se sono
già presenti, per esempio perché create per un altro batch GovPay sullo stesso
database, non vanno ricreate.

I metadati delle esecuzioni crescono nel tempo: gli script in ``sql/cleanup/``
(uno per database, con lo script ``spring-batch-cleanup.sh``) cancellano quelli
delle esecuzioni vecchie e vanno pianificati periodicamente.

Jar standalone
--------------

Il jar usa ``PropertiesLauncher``: la proprietà ``loader.path`` indica la
directory dei driver JDBC. Le altre proprietà, descritte in
:ref:`componenti_rt_configurazione`, si passano da riga di comando o in un file
``application.properties``. Configurazione minima per PostgreSQL, con lo
scheduler interno:

.. code-block:: bash

   java -Dloader.path=./jdbc-drivers \
        -Dserver.port=10006 \
        -Dspring.datasource.url=jdbc:postgresql://localhost:5432/govpay \
        -Dspring.datasource.username=govpay \
        -Dspring.datasource.password=<password> \
        -Dgovpay.url=http://localhost:8080/govpay-api-pagopa/internal/PagamentiTelematiciCCPservice \
        -Dgovpay.auth.username=<utente> \
        -Dgovpay.auth.password=<password> \
        -jar govpay-rt-batch-<versione>.jar

Senza ``server.port`` il batch risponde sulla porta ``8080``; ``10006`` è la
porta della Base URL proposta dall'installer di GovPay, mentre il container usa
``10001``. Il servizio è pronto quando l'health check risponde ``UP``:

.. code-block:: bash

   curl http://localhost:10006/actuator/health

Per un'esecuzione singola, pianificata da un cron esterno, si aggiunge
``--spring.profiles.active=cron`` (:ref:`componenti_rt_esecuzione`).

Servizio systemd
----------------

Per eseguire il jar come servizio di sistema, con lo scheduler interno, si usa
la seguente disposizione:

.. list-table::
   :header-rows: 1
   :widths: 45 55

   * - Percorso
     - Contenuto
   * - ``/opt/govpay-rt/govpay-rt-batch.jar``
     - Il jar della release, rinominato senza versione.
   * - ``/opt/govpay-rt/jdbc-drivers/``
     - Il driver JDBC del database.
   * - ``/etc/govpay-rt/application.properties``
     - La configurazione (:ref:`componenti_rt_configurazione`), leggibile solo
       dall'utente del servizio perché contiene le password del database e
       dell'utenza verso GovPay.

Il servizio gira con l'utente di sistema ``govpay``:

.. code-block:: bash

   sudo useradd --system --home-dir /opt/govpay-rt --shell /usr/sbin/nologin govpay
   sudo chown -R root:govpay /opt/govpay-rt /etc/govpay-rt
   sudo chmod 640 /etc/govpay-rt/application.properties

Se l'utente esiste già, per esempio perché sulla stessa macchina gira il GDE,
il comando ``useradd`` si salta.

Esempio di ``/etc/govpay-rt/application.properties`` per PostgreSQL:

.. code-block:: properties

   server.port=10006
   spring.datasource.url=jdbc:postgresql://localhost:5432/govpay
   spring.datasource.username=govpay
   spring.datasource.password=<password>
   govpay.url=http://localhost:8080/govpay-api-pagopa/internal/PagamentiTelematiciCCPservice
   govpay.auth.username=<utente>
   govpay.auth.password=<password>

Unit ``/etc/systemd/system/govpay-rt.service``:

.. code-block:: ini

   [Unit]
   Description=GovPay - Recupero delle Ricevute Telematiche (govpay-rt-batch)
   After=network-online.target govpay-gde.service
   Wants=network-online.target

   [Service]
   Type=simple
   User=govpay
   Group=govpay
   WorkingDirectory=/opt/govpay-rt
   Environment="JAVA_OPTS=-XX:MaxRAMPercentage=80"
   ExecStart=/usr/bin/java $JAVA_OPTS \
       -Dloader.path=/opt/govpay-rt/jdbc-drivers \
       -jar /opt/govpay-rt/govpay-rt-batch.jar \
       --spring.config.additional-location=optional:file:/etc/govpay-rt/
   SuccessExitStatus=143
   Restart=on-failure
   RestartSec=10

   [Install]
   WantedBy=multi-user.target

``--spring.config.additional-location`` aggiunge il file di
``/etc/govpay-rt/`` alla configurazione inclusa nel jar, sovrascrivendone le
proprietà. Il batch scrive i propri eventi sul Giornale degli Eventi: se il GDE
gira sulla stessa macchina come servizio ``govpay-gde``
(:ref:`componenti_gde_dispiegamento`), ``After=`` fa partire il batch dopo di
lui, così gli eventi della prima esecuzione non vanno persi; se il servizio
non esiste la dipendenza è ignorata. Se il database è sulla stessa macchina,
aggiungere anche il suo servizio a ``After=`` (per esempio
``postgresql.service``).

Attivazione, avvio e controllo:

.. code-block:: bash

   sudo systemctl daemon-reload
   sudo systemctl enable --now govpay-rt
   systemctl status govpay-rt
   journalctl -u govpay-rt -f

Senza ``logging.file.name`` il log va sullo standard output e quindi nel
journal di sistema.

.. warning::

   Il servizio non applica autenticazione: la porta del batch non deve essere
   raggiungibile dall'esterno, per esempio limitandola con il firewall ai soli
   host di GovPay.

Più nodi
--------

Il batch può girare su più nodi collegati allo stesso database: i metadati
Spring Batch impediscono che ``rtRetrieveJob`` parta su un nodo mentre è in
esecuzione su un altro. Ogni nodo deve avere un ``govpay.batch.cluster-id``
diverso, altrimenti un'esecuzione in corso altrove è attribuita al nodo
corrente e log, API e metriche non indicano il nodo reale.

Se la proprietà non è impostata, il valore è il nome dell'host: la variabile
d'ambiente ``HOSTNAME`` se è passata alla JVM, altrimenti il nome restituito
dal sistema operativo, e solo se nessuno dei due è disponibile
``GovPay-Batch``, uguale su tutti i nodi. Sulle macchine con un nome host
distinto non serve configurare nulla; altrimenti si imposta un valore per nodo,
con la variabile ``GOVPAY_BATCH_CLUSTER_ID`` o con la proprietà:

.. code-block:: properties

   govpay.batch.cluster-id=rt-batch-nodo1

Nel container il valore è impostato dall'entrypoint
(:ref:`componenti_rt_docker`). Il comportamento delle esecuzioni con più nodi
è descritto in :ref:`componenti_rt_esecuzione`.

War su application server
-------------------------

Il war (profilo Maven ``war``, non allegato alle release) si installa su un
servlet container Jakarta EE 11, per esempio Apache Tomcat 11, e usa un
datasource JNDI dell'application server, indicato con la proprietà
``spring.datasource.jndi-name``. Su Tomcat, dove è installato GovPay, può usare
lo stesso datasource globale ``it.govpay.datasource`` che l'installazione di
GovPay definisce in ``conf/server.xml`` (:ref:`inst_dispiegamento`).

1. Creare il file di contesto
   ``<TOMCAT_HOME>/conf/Catalina/localhost/govpay-rt-batch.xml``, che collega
   il datasource globale e indica la directory della configurazione:

   .. code-block:: xml

      <Context>
          <ResourceLink global="it.govpay.datasource" name="it.govpay.datasource"
                        type="javax.sql.DataSource"/>
          <Environment name="spring.config.additional-location"
                       value="optional:file:/etc/govpay-rt/"
                       type="java.lang.String"/>
      </Context>

2. Creare ``/etc/govpay-rt/application.properties`` con il datasource JNDI e
   le credenziali verso GovPay:

   .. code-block:: properties

      spring.datasource.jndi-name=java:comp/env/it.govpay.datasource
      govpay.url=http://localhost:8080/govpay-api-pagopa/internal/PagamentiTelematiciCCPservice
      govpay.auth.username=<utente>
      govpay.auth.password=<password>

3. Copiare il war in ``<TOMCAT_HOME>/webapps/govpay-rt-batch.war``. Il nome del
   file determina il contesto: l'API del batch risponde su
   ``http://<host>:<porta>/govpay-rt-batch/api/batch``, che è anche la Base URL
   da indicare in GovPay per il Batch Recupero RT.

4. Verificare l'avvio:

   .. code-block:: bash

      curl http://localhost:8080/govpay-rt-batch/actuator/health

Con il war la porta è quella di Tomcat: ``server.port`` e le proprietà del pool
``spring.datasource.hikari.*`` non si applicano, e l'isolamento delle
transazioni è quello del datasource dell'application server. Il cluster-id
predefinito è il nome dell'host, condiviso con gli altri batch installati
sullo stesso server: va bene, perché ogni batch ha i propri job, ma tra server
diversi i nomi devono essere distinti.
