.. _componenti_maggioli_dispiegamento:

Dispiegamento
=============

Il batch è distribuito come jar eseguibile, da avviare direttamente o come
servizio di sistema, e come immagine Docker, descritta in
:ref:`componenti_maggioli_docker`. Il war per application server si produce
dai sorgenti.

Requisiti:

- JDK 21;
- il database di GovPay già installato, con le tabelle ``jppa_config``,
  ``rpt``, ``versamenti``, ``singoli_versamenti``, ``connettori`` e
  ``configurazione``;
- le tabelle del batch, descritte in `Schema del database`_;
- il gateway Maggioli JPPA raggiungibile dal batch.

Artefatti
---------

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Origine
     - Dove si trova
   * - Release
     - Allegati alla `release GitHub
       <https://github.com/link-it/govpay-maggioli-jppa/releases>`_ come
       ``govpay-maggioli-jppa-batch-<versione>.jar`` e ``sql.zip`` (script
       SQL). Il war non è allegato alle release.
   * - Sviluppo (versione SNAPSHOT)
     - Nell'immagine ``linkitaly/govpay-maggioli-jppa-dev:<versione>``, in
       ``/opt/govpay-maggioli-jppa/govpay-maggioli-jppa-batch.jar``.
   * - Qualsiasi build
     - Artifact ``govpay-maggioli-jppa-batch`` della run di GitHub Actions,
       con il jar e ``sql.zip``.
   * - Build locale
     - ``mvn clean install -P jar`` oppure ``-P war`` (JDK 21, Maven 3.8.1 o
       successivo), in ``target/govpay-maggioli-jppa-batch.jar`` o
       ``target/govpay-maggioli-jppa-batch.war``. Con ``-Pjar,dist`` si
       produce anche ``target/sql.zip``.

Driver JDBC
-----------

I driver JDBC **non sono inclusi** né nel jar né nel war e vanno forniti a
runtime: per il jar in una directory indicata all'avvio, per il war nella
directory ``lib`` dell'application server, dove si trovano già se vi è
installato GovPay.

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

Il batch non modifica lo schema: all'avvio Hibernate verifica che le tabelle
mappate esistano con le colonne attese (``spring.jpa.hibernate.ddl-auto=validate``).
Prima del primo avvio, nel database di GovPay devono esistere:

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Tabelle
     - Script in ``sql.zip``
   * - Metadati Spring Batch (``batch_job_*``, ``batch_step_*``)
     - ``sql/spring-batch/schema-<database>.sql``. Possono essere già presenti
       se nello stesso database è installato un altro batch GovPay.
   * - ``jppa_notifiche``, tabella di lavoro svuotata a ogni esecuzione
     - ``sql/<database>/create-db.sql`` (anche in
       `src/main/resources/sql <https://github.com/link-it/govpay-maggioli-jppa/tree/3.11.x/src/main/resources/sql>`__).

Esempio per PostgreSQL:

.. code-block:: bash

   unzip sql.zip
   psql -h localhost -U govpay -d govpay -f sql/spring-batch/schema-postgresql.sql
   psql -h localhost -U govpay -d govpay -f sql/postgresql/create-db.sql

L'immagine Docker esegue gli script delle tabelle che mancano se
``GOVPAY_MAGGIOLI_JPPA_POP_DB_SKIP=FALSE`` (:ref:`componenti_maggioli_docker`).
Gli script in ``sql/cleanup/`` cancellano i metadati delle esecuzioni vecchie e
vanno pianificati periodicamente.

Jar standalone
--------------

Il jar usa ``PropertiesLauncher``: la proprietà ``loader.path`` indica la
directory dei driver JDBC. Le altre proprietà, descritte in
:ref:`componenti_maggioli_configurazione`, si passano da riga di comando o in un
file ``application.properties``. Configurazione minima per PostgreSQL, con lo
scheduler interno:

.. code-block:: bash

   java -Dloader.path=./jdbc-drivers \
        -Dserver.port=10007 \
        -Dspring.datasource.url=jdbc:postgresql://localhost:5432/govpay \
        -Dspring.datasource.username=govpay \
        -Dspring.datasource.password=<password> \
        -jar govpay-maggioli-jppa-batch-<versione>.jar

Senza ``server.port`` il servizio risponde sulla porta ``8080``; ``10007`` è la
porta della Base URL proposta dall'installer di GovPay. Il servizio è pronto
quando l'health check risponde ``UP``:

.. code-block:: bash

   curl http://localhost:10007/actuator/health

Per l'esecuzione singola con il profilo ``cron`` vedi
:ref:`componenti_maggioli_esecuzione`.

Servizio systemd
----------------

Per eseguire il jar come servizio di sistema, con lo scheduler interno, si usa
la seguente disposizione:

.. list-table::
   :header-rows: 1
   :widths: 45 55

   * - Percorso
     - Contenuto
   * - ``/opt/govpay-maggioli/govpay-maggioli-jppa.jar``
     - Il jar della release, rinominato senza versione.
   * - ``/opt/govpay-maggioli/jdbc-drivers/``
     - Il driver JDBC del database.
   * - ``/etc/govpay-maggioli/application.properties``
     - La configurazione (:ref:`componenti_maggioli_configurazione`), leggibile
       solo dall'utente del servizio perché contiene la password del database.

Il servizio gira con l'utente di sistema ``govpay``:

.. code-block:: bash

   sudo useradd --system --home-dir /opt/govpay-maggioli --shell /usr/sbin/nologin govpay
   sudo chown -R root:govpay /opt/govpay-maggioli /etc/govpay-maggioli
   sudo chmod 640 /etc/govpay-maggioli/application.properties

Se l'utente ``govpay`` esiste già, per esempio perché sulla stessa macchina
gira il GDE, il primo comando va saltato.

Esempio di ``/etc/govpay-maggioli/application.properties`` per PostgreSQL:

.. code-block:: properties

   server.port=10007
   spring.datasource.url=jdbc:postgresql://localhost:5432/govpay
   spring.datasource.username=govpay
   spring.datasource.password=<password>
   govpay.batch.cluster-id=nodo1

Unit ``/etc/systemd/system/govpay-maggioli.service``:

.. code-block:: ini

   [Unit]
   Description=GovPay - Notifica delle ricevute a Maggioli JPPA (govpay-maggioli-jppa)
   After=network-online.target govpay-gde.service
   Wants=network-online.target

   [Service]
   Type=simple
   User=govpay
   Group=govpay
   WorkingDirectory=/opt/govpay-maggioli
   Environment="JAVA_OPTS=-XX:MaxRAMPercentage=80"
   ExecStart=/usr/bin/java $JAVA_OPTS \
       -Dloader.path=/opt/govpay-maggioli/jdbc-drivers \
       -jar /opt/govpay-maggioli/govpay-maggioli-jppa.jar \
       --spring.config.additional-location=optional:file:/etc/govpay-maggioli/
   SuccessExitStatus=143
   Restart=on-failure
   RestartSec=10

   [Install]
   WantedBy=multi-user.target

``--spring.config.additional-location`` aggiunge il file di
``/etc/govpay-maggioli/`` alla configurazione inclusa nel jar, sovrascrivendone
le proprietà. ``After=govpay-gde.service`` fa partire il batch dopo il
Giornale degli Eventi, se è installato come servizio sulla stessa macchina
(:ref:`componenti_gde_dispiegamento`): il batch vi scrive gli eventi di login e
di notifica e quelli prodotti con il GDE non ancora attivo andrebbero persi.
Senza il servizio ``govpay-gde`` la riga non ha effetto. Se il database è sulla
stessa macchina, aggiungere anche il suo servizio a ``After=`` (per esempio
``postgresql.service``).

Attivazione, avvio e controllo:

.. code-block:: bash

   sudo systemctl daemon-reload
   sudo systemctl enable --now govpay-maggioli
   systemctl status govpay-maggioli
   journalctl -u govpay-maggioli -f

Senza ``logging.file.name`` il log va sullo standard output e quindi nel
journal di sistema.

.. warning::

   L'API REST del batch e gli endpoint actuator non applicano autenticazione:
   la porta non deve essere raggiungibile dall'esterno, per esempio
   limitandola con il firewall ai soli host di GovPay.

War su application server
-------------------------

Il war si produce dai sorgenti con ``mvn clean install -P war``
(``target/govpay-maggioli-jppa-batch.war``) e richiede un application server
Jakarta EE 11 (Servlet 6.1), per esempio Apache Tomcat 11. Il batch gira con lo
scheduler interno.

Il war usa il datasource dell'application server, indicato con la proprietà
``spring.datasource.jndi-name``; se è impostata, le altre proprietà
``spring.datasource.*`` sono ignorate. Su Tomcat 11, dove è installato GovPay,
può usare lo stesso datasource globale ``it.govpay.datasource`` che
l'installazione di GovPay definisce in ``conf/server.xml``
(:ref:`inst_dispiegamento`).

1. Creare il file di contesto
   ``<TOMCAT_HOME>/conf/Catalina/localhost/govpay-maggioli-jppa.xml``, che
   collega il datasource globale e indica la directory della configurazione:

   .. code-block:: xml

      <Context>
          <ResourceLink global="it.govpay.datasource" name="it.govpay.datasource"
                        type="javax.sql.DataSource"/>
          <Environment name="spring.config.additional-location"
                       value="optional:file:/etc/govpay-maggioli/"
                       type="java.lang.String"/>
      </Context>

2. Creare ``/etc/govpay-maggioli/application.properties`` con il datasource
   JNDI:

   .. code-block:: properties

      spring.datasource.jndi-name=java:comp/env/it.govpay.datasource
      govpay.batch.cluster-id=nodo1

3. Copiare il war in ``<TOMCAT_HOME>/webapps/govpay-maggioli-jppa.war``. Il nome
   del file determina il contesto: l'API REST risponde su
   ``http://<host>:<porta>/govpay-maggioli-jppa/api/batch``, che è anche la
   Base URL da indicare in ``it.govpay.batch.maggioli.endpoint.url``.

4. Verificare l'avvio:

   .. code-block:: bash

      curl http://localhost:8080/govpay-maggioli-jppa/actuator/health

Con il war la porta è quella di Tomcat: ``server.port`` e le proprietà del pool
``spring.datasource.hikari.*`` non si applicano, perché il pool è quello del
datasource dell'application server; anche l'isolamento delle transazioni è
quello del datasource.

Più nodi
--------

Il batch può girare su più nodi contro lo stesso database. Le esecuzioni sono
coordinate tramite i metadati Spring Batch: se il job risulta già in
esecuzione su un altro nodo, un nuovo avvio viene rifiutato. Su ogni nodo:

- ``govpay.batch.cluster-id`` deve essere diverso, perché identifica il nodo
  nelle esecuzioni e negli eventi del GDE; nel container è impostato
  all'indirizzo IP;
- ``govpay.batch.stale-threshold-minutes`` (default ``120``) indica dopo quanti
  minuti senza aggiornamenti un'esecuzione in corso, per esempio di un nodo
  caduto, è considerata bloccata e può essere superata;
- ``govpay.batch.job-repository.jdbc.enabled`` deve restare ``true``: senza i
  metadati su database il coordinamento non funziona.

In alternativa si può tenere lo scheduler interno su un solo nodo e disattivarlo
sugli altri con ``govpay.batch.enabled=false``, lasciando l'API REST
disponibile.
