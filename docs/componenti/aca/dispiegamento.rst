.. _componenti_aca_dispiegamento:

Dispiegamento
=============

Il batch è distribuito come jar eseguibile, da avviare direttamente, come
servizio di sistema o da un cron esterno, e come immagine Docker, descritta in
:ref:`componenti_aca_docker`. Il war per application server si produce con la
build locale.

Requisiti:

- JDK 21;
- il database di GovPay già installato: il batch non crea le tabelle di
  GovPay;
- le viste del batch e le tabelle dei metadati Spring Batch, create con gli
  script descritti in `Schema del database`_.

Artefatti
---------

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Origine
     - Dove si trova
   * - Release
     - Allegati alla `release GitHub
       <https://github.com/link-it/govpay-aca-batch/releases>`_ come
       ``govpay-aca-batch-<versione>.jar`` e ``sql.zip``.
   * - Sviluppo (versione SNAPSHOT)
     - Nell'immagine ``linkitaly/govpay-aca-batch-dev:<versione>``, in
       ``/opt/govpay-aca/govpay-aca-batch.jar``; gli script SQL in
       ``/opt/sql``.
   * - Qualsiasi build
     - Artifact ``govpay-aca-batch`` della run di GitHub Actions, con
       ``govpay-aca-batch.jar`` e ``sql.zip`` (conservato 90 giorni).
   * - Build locale
     - ``mvn clean install -P jar`` oppure ``-P war`` (JDK 21, Maven 3.8.1 o
       successivo), in ``target/govpay-aca-batch.jar`` o
       ``target/govpay-aca-batch.war``. ``mvn clean install -Pjar,dist``
       produce anche ``target/sql.zip``.

Il war non è allegato alle release né incluso nell'immagine Docker.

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
   * - MySQL / MariaDB
     - `mysql-connector-j-26.10.0.jar <https://repo1.maven.org/maven2/com/mysql/mysql-connector-j/26.10.0/mysql-connector-j-26.10.0.jar>`_
   * - Oracle
     - `ojdbc11-23.26.4.0.0.jar <https://repo1.maven.org/maven2/com/oracle/database/jdbc/ojdbc11/23.26.4.0.0/ojdbc11-23.26.4.0.0.jar>`_
   * - SQL Server
     - `mssql-jdbc-13.6.3.jre11.jar <https://repo1.maven.org/maven2/com/microsoft/sqlserver/mssql-jdbc/13.6.3.jre11/mssql-jdbc-13.6.3.jre11.jar>`_

Schema del database
-------------------

Prima del primo avvio, nel database di GovPay devono esistere:

- le tabelle dei metadati Spring Batch, create con
  ``sql/spring-batch/schema-<database>.sql`` di ``sql.zip``. Possono esistere
  già se nello stesso database girano altri batch GovPay;
- le viste del batch ``v_versamenti_gpd`` e ``v_sng_versamenti_gpd``, create
  con ``sql/<database>/create-db.sql``, con ``<database>`` uguale a
  ``postgresql``, ``mysql``, ``oracle``, ``sqlserver`` o ``hsql``.

Contenuto di ``sql.zip``:

.. list-table::
   :header-rows: 1
   :widths: 35 65

   * - Percorso
     - Contenuto
   * - ``sql/spring-batch/``
     - Schema dei metadati Spring Batch per ogni database, così come lo
       distribuisce Spring Batch.
   * - ``sql/<database>/create-db.sql``
     - Viste del batch.
   * - ``sql/<database>/patch/``
     - Aggiornamenti delle viste.
   * - ``sql/cleanup/``
     - Svecchiamento dei metadati Spring Batch:
       ``spring-batch-cleanup-<database>.sql`` e lo script
       ``spring-batch-cleanup.sh``, che cancellano le esecuzioni anteriori a
       una data di taglio.
   * - ``sql/VERSION``
     - Versione del batch e di Spring Batch a cui si riferiscono gli script.

Esempio per PostgreSQL:

.. code-block:: bash

   unzip sql.zip
   psql -h dbhost -U govpay -d govpay -f sql/spring-batch/schema-postgresql.sql
   psql -h dbhost -U govpay -d govpay -f sql/postgresql/create-db.sql

Su SQL Server l'immagine Docker crea le tabelle Spring Batch con i nomi in
minuscolo, come quelle di GovPay, perché la validazione di Hibernate confronta
i nomi rispettando maiuscole e minuscole: nell'installazione manuale si fa lo
stesso, convertendo lo script prima di eseguirlo.

.. code-block:: bash

   tr 'A-Z' 'a-z' < sql/spring-batch/schema-sqlserver.sql > schema-sqlserver-minuscolo.sql

L'immagine Docker crea da sola le tabelle e le viste che mancano se
``GOVPAY_ACA_POP_DB_SKIP=FALSE`` (:ref:`componenti_aca_docker`).

I metadati Spring Batch crescono a ogni esecuzione: gli script di
``sql/cleanup/`` vanno pianificati periodicamente. Non filtrano sullo stato
delle esecuzioni, quindi vanno eseguiti a batch fermo oppure con una data di
taglio abbastanza indietro nel tempo.

Aggiornamento a GovPay 3.10.0
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dalla 3.10.0 il core salva la causale del versamento in chiaro, non più
codificata in base64, e la sua patch converte i dati esistenti
(:ref:`update_ambiente_310_causale`). La vista ``v_versamenti_gpd`` deve
leggere la colonna senza decodificarla: sui dati convertiti la vista
precedente va in errore (PostgreSQL) o restituisce testo errato.

Nello stesso aggiornamento, a batch fermo e dopo la patch 3.10.0 del core, si
esegue ``sql/<database>/patch/3.10.0.sql``: elimina ``v_versamenti_gpd`` e la
ricrea nella forma di ``create-db.sql``. Personalizzazioni della vista fatte
sull'installazione, come filtri aggiuntivi, e permessi dati su di essa ad altri
utenti vanno riapplicati dopo lo script.

L'immagine Docker non esegue la patch: con ``GOVPAY_ACA_POP_DB_SKIP=FALSE``
crea solo le viste che mancano.

Jar standalone
--------------

Il jar usa ``PropertiesLauncher``: la proprietà ``loader.path`` indica la
directory dei driver JDBC. Le altre proprietà, descritte in
:ref:`componenti_aca_configurazione`, si passano da riga di comando o in un
file ``application.properties``. Configurazione minima per PostgreSQL, con lo
scheduler interno:

.. code-block:: bash

   java -Dloader.path=./jdbc-drivers \
        -Dserver.port=10001 \
        -Dspring.datasource.url=jdbc:postgresql://localhost:5432/govpay \
        -Dspring.datasource.username=govpay \
        -Dspring.datasource.password=<password> \
        -jar govpay-aca-batch-<versione>.jar

Senza ``server.port`` il jar risponde sulla porta ``8080``; ``10001`` è la
porta dell'immagine Docker e della URL proposta dall'installer di GovPay per
l'avvio dalla console. Il batch è pronto quando l'health check risponde
``UP``:

.. code-block:: bash

   curl http://localhost:10001/actuator/health

Per l'esecuzione singola, pianificata da un cron esterno, si aggiungono il
profilo ``cron`` e ``--spring.main.web-application-type=none``: il processo
esegue il job e termina (:ref:`componenti_aca_esecuzione`).

.. code-block:: bash

   java -Dloader.path=./jdbc-drivers \
        -Dspring.datasource.url=jdbc:postgresql://localhost:5432/govpay \
        -Dspring.datasource.username=govpay \
        -Dspring.datasource.password=<password> \
        -jar govpay-aca-batch-<versione>.jar \
        --spring.profiles.active=cron --spring.main.web-application-type=none

Esempio di crontab per un'esecuzione ogni 10 minuti, con le altre proprietà in
un file esterno:

.. code-block:: text

   */10 * * * * /usr/bin/java -Dloader.path=/opt/govpay-aca/jdbc-drivers -jar /opt/govpay-aca/govpay-aca-batch.jar --spring.profiles.active=cron --spring.main.web-application-type=none --spring.config.additional-location=optional:file:/etc/govpay-aca/

Servizio systemd
----------------

Per eseguire il jar con lo scheduler interno come servizio di sistema si usa
la seguente disposizione:

.. list-table::
   :header-rows: 1
   :widths: 45 55

   * - Percorso
     - Contenuto
   * - ``/opt/govpay-aca/govpay-aca-batch.jar``
     - Il jar della release, rinominato senza versione.
   * - ``/opt/govpay-aca/jdbc-drivers/``
     - Il driver JDBC del database.
   * - ``/etc/govpay-aca/application.properties``
     - La configurazione (:ref:`componenti_aca_configurazione`), leggibile solo
       dall'utente del servizio perché contiene la password del database.

Il servizio gira con l'utente di sistema ``govpay``:

.. code-block:: bash

   sudo useradd --system --home-dir /opt/govpay-aca --shell /usr/sbin/nologin govpay
   sudo chown -R root:govpay /opt/govpay-aca /etc/govpay-aca
   sudo chmod 640 /etc/govpay-aca/application.properties

Se l'utente ``govpay`` esiste già, per esempio perché sulla stessa macchina
gira il servizio del GDE, il comando ``useradd`` va saltato.

Esempio di ``/etc/govpay-aca/application.properties`` per PostgreSQL:

.. code-block:: properties

   server.port=10001
   spring.datasource.url=jdbc:postgresql://localhost:5432/govpay
   spring.datasource.username=govpay
   spring.datasource.password=<password>

Unit ``/etc/systemd/system/govpay-aca.service``:

.. code-block:: ini

   [Unit]
   Description=GovPay - Archivio Centralizzato Avvisi (govpay-aca-batch)
   After=network-online.target govpay-gde.service
   Wants=network-online.target

   [Service]
   Type=simple
   User=govpay
   Group=govpay
   WorkingDirectory=/opt/govpay-aca
   Environment="JAVA_OPTS=-XX:MaxRAMPercentage=80"
   ExecStart=/usr/bin/java $JAVA_OPTS \
       -Dloader.path=/opt/govpay-aca/jdbc-drivers \
       -jar /opt/govpay-aca/govpay-aca-batch.jar \
       --spring.config.additional-location=optional:file:/etc/govpay-aca/
   SuccessExitStatus=143
   Restart=on-failure
   RestartSec=10

   [Install]
   WantedBy=multi-user.target

Il batch scrive eventi sul Giornale degli Eventi: ``After=govpay-gde.service``
fa partire il batch dopo il servizio del GDE (:ref:`componenti_gde_dispiegamento`)
quando i due sono sulla stessa macchina, così gli eventi dei primi cicli non
vanno persi. È solo un ordinamento: se il GDE non c'è o è su un'altra macchina
il batch parte comunque. Se il database è sulla stessa macchina, aggiungere il
suo servizio a ``After=`` (per esempio ``postgresql.service``).

``--spring.config.additional-location`` aggiunge il file di
``/etc/govpay-aca/`` alla configurazione inclusa nel jar, sovrascrivendone le
proprietà.

Attivazione, avvio e controllo:

.. code-block:: bash

   sudo systemctl daemon-reload
   sudo systemctl enable --now govpay-aca
   systemctl status govpay-aca
   journalctl -u govpay-aca -f

Senza ``logging.file.name`` il log va sullo standard output e quindi nel
journal di sistema.

.. warning::

   Il batch non applica autenticazione: la porta dell'API REST e degli
   endpoint actuator non deve essere raggiungibile dall'esterno, per esempio
   limitandola con il firewall ai soli host di GovPay e del monitoraggio.

Più nodi
--------

Il batch può girare su più nodi collegati allo stesso database: i metadati
Spring Batch impediscono che ``gpdSenderJob`` parta su un nodo mentre è in
esecuzione su un altro. Ogni nodo deve avere un
``it.govpay.gpd.batch.clusterId`` diverso, altrimenti un'esecuzione in corso
altrove è attribuita al nodo corrente e log, API e metriche non indicano il
nodo reale.

Se la proprietà non è impostata, il valore è il nome dell'host: la variabile
d'ambiente ``HOSTNAME`` se è passata alla JVM, altrimenti il nome restituito
dal sistema operativo, e solo se nessuno dei due è disponibile
``GovPay-Batch``, uguale su tutti i nodi. Sulle macchine con un nome host
distinto non serve configurare nulla; altrimenti va impostato un valore per
nodo:

.. code-block:: properties

   it.govpay.gpd.batch.clusterId=aca-batch-nodo1

Nel container il valore è impostato dall'entrypoint
(:ref:`componenti_aca_docker`).

War su application server
-------------------------

Con ``mvn clean install -P war`` si ottiene ``target/govpay-aca-batch.war``,
da installare su un application server. Il war non contiene i driver JDBC e
usa il datasource dell'application server, indicato con la proprietà
``spring.datasource.jndi-name``; gira con lo scheduler interno. Su Apache
Tomcat 11, dove è installato GovPay, può usare lo stesso datasource globale
``it.govpay.datasource`` che l'installazione di GovPay definisce in
``conf/server.xml`` (:ref:`inst_dispiegamento`).

1. Creare il file di contesto
   ``<TOMCAT_HOME>/conf/Catalina/localhost/govpay-aca-batch.xml``, che collega
   il datasource globale e indica la directory della configurazione:

   .. code-block:: xml

      <Context>
          <ResourceLink global="it.govpay.datasource" name="it.govpay.datasource"
                        type="javax.sql.DataSource"/>
          <Environment name="spring.config.additional-location"
                       value="optional:file:/etc/govpay-aca/"
                       type="java.lang.String"/>
      </Context>

2. Creare ``/etc/govpay-aca/application.properties`` con il datasource JNDI:

   .. code-block:: properties

      spring.datasource.jndi-name=java:comp/env/it.govpay.datasource

3. Copiare il war in ``<TOMCAT_HOME>/webapps/govpay-aca-batch.war``. Il nome
   del file determina il contesto: l'API REST risponde su
   ``http://<host>:<porta>/govpay-aca-batch/api/batch``, che è anche la URL da
   indicare in ``it.govpay.batch.aca.endpoint.url`` di GovPay.

4. Verificare l'avvio:

   .. code-block:: bash

      curl http://localhost:8080/govpay-aca-batch/actuator/health

Con il war la porta è quella di Tomcat: ``server.port`` e le proprietà del pool
``spring.datasource.hikari.*`` non si applicano, perché il pool è quello del
datasource dell'application server, e anche l'isolamento delle transazioni è
quello del datasource.

Il cluster-id predefinito è il nome dell'host, condiviso con gli altri batch
installati sullo stesso server: va bene, perché ogni batch ha i propri job, ma
tra server diversi i nomi devono essere distinti (`Più nodi`_).
