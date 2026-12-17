.. _componenti_stampe_dispiegamento:

Dispiegamento
=============

Il servizio di stampa è distribuito in tre forme: un jar eseguibile, da avviare
direttamente o come servizio di sistema, un war da installare su application
server e un'immagine Docker, descritta in :ref:`componenti_stampe_docker`.

Requisiti:

- JDK 21.

Il servizio non usa database: non servono driver JDBC né configurazione di un
datasource. I font e i layout degli avvisi sono inclusi nel jar.

Artefatti
---------

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Origine
     - Dove si trova
   * - Release
     - Allegati alla `release GitHub
       <https://github.com/link-it/govpay-stampe-api/releases>`_ come
       ``govpay-stampe-api-<versione>.jar`` e ``govpay-stampe-api-<versione>.war``.
       La linea 2.1, quella di GovPay 3.11, non ha ancora una release.
   * - Sviluppo (versione SNAPSHOT)
     - Nell'immagine ``linkitaly/govpay-stampe-api-dev:<versione>`` (per
       GovPay 3.11 ``2.1.0-SNAPSHOT``), in
       ``/opt/govpay-stampe/govpay-stampe-api.jar``. L'immagine contiene solo
       il jar.
   * - Qualsiasi build
     - Artifact ``govpay-stampe-api`` della run di GitHub Actions (conservato
       90 giorni).
   * - Build locale
     - ``mvn clean install -P jar`` oppure ``-P war`` (JDK 21, Maven 3.8.1 o
       successivo), in ``target/govpay-stampe-api.jar`` o
       ``target/govpay-stampe-api.war``.

Jar standalone
--------------

Le proprietà, descritte in :ref:`componenti_stampe_configurazione`, si passano
da riga di comando o in un file ``application.properties``. Nessuna è
obbligatoria; senza ``server.port`` il servizio ascolta sulla porta ``8080``.
Per usare la stessa porta del container:

.. code-block:: bash

   java -Dserver.port=10003 -jar govpay-stampe-api-<versione>.jar

Il servizio è pronto quando l'health check risponde ``UP``:

.. code-block:: bash

   curl http://localhost:10003/actuator/health

Servizio systemd
----------------

Per eseguire il jar come servizio di sistema si usa la seguente disposizione:

.. list-table::
   :header-rows: 1
   :widths: 45 55

   * - Percorso
     - Contenuto
   * - ``/opt/govpay-stampe/govpay-stampe-api.jar``
     - Il jar della release, rinominato senza versione.
   * - ``/etc/govpay-stampe/application.properties``
     - La configurazione (:ref:`componenti_stampe_configurazione`).

Il servizio gira con l'utente di sistema ``govpay``:

.. code-block:: bash

   sudo useradd --system --home-dir /opt/govpay-stampe --shell /usr/sbin/nologin govpay
   sudo chown -R root:govpay /opt/govpay-stampe /etc/govpay-stampe

Esempio di ``/etc/govpay-stampe/application.properties``:

.. code-block:: properties

   server.port=10003
   logging.file.name=/var/log/govpay-stampe/govpay-stampe-api.log

Con ``logging.file.name`` la directory del log deve esistere ed essere
scrivibile dall'utente del servizio:

.. code-block:: bash

   sudo install -d -o govpay -g govpay /var/log/govpay-stampe

Unit ``/etc/systemd/system/govpay-stampe.service``:

.. code-block:: ini

   [Unit]
   Description=GovPay - Stampe (govpay-stampe-api)
   After=network-online.target
   Wants=network-online.target

   [Service]
   Type=simple
   User=govpay
   Group=govpay
   WorkingDirectory=/opt/govpay-stampe
   Environment="JAVA_OPTS=-XX:MaxRAMPercentage=80"
   ExecStart=/usr/bin/java $JAVA_OPTS \
       -jar /opt/govpay-stampe/govpay-stampe-api.jar \
       --spring.config.additional-location=optional:file:/etc/govpay-stampe/
   SuccessExitStatus=143
   Restart=on-failure
   RestartSec=10

   [Install]
   WantedBy=multi-user.target

``--spring.config.additional-location`` aggiunge il file di
``/etc/govpay-stampe/`` alla configurazione inclusa nel jar, sovrascrivendone le
proprietà.

Attivazione, avvio e controllo:

.. code-block:: bash

   sudo systemctl daemon-reload
   sudo systemctl enable --now govpay-stampe
   systemctl status govpay-stampe
   journalctl -u govpay-stampe -f

Senza ``logging.file.name`` il log va sullo standard output e quindi nel
journal di sistema.

.. warning::

   Il servizio non applica autenticazione: la sua porta non deve essere
   raggiungibile dall'esterno, per esempio limitandola con il firewall ai soli
   host dei componenti GovPay che lo chiamano.

War su application server
-------------------------

Il war si installa su un servlet container Jakarta EE 11, per esempio Apache
Tomcat 11, anche lo stesso su cui è installato GovPay. Non serve alcun
datasource.

1. Facoltativo: per una configurazione esterna al war, creare il file di
   contesto ``<TOMCAT_HOME>/conf/Catalina/localhost/govpay-stampe-api.xml``,
   che indica la directory della configurazione:

   .. code-block:: xml

      <Context>
          <Environment name="spring.config.additional-location"
                       value="optional:file:/etc/govpay-stampe/"
                       type="java.lang.String"/>
      </Context>

   e mettere le proprietà in ``/etc/govpay-stampe/application.properties``,
   per esempio ``logging.level.it.govpay=DEBUG``.

2. Copiare il war in ``<TOMCAT_HOME>/webapps/govpay-stampe-api.war``. Il nome
   del file determina il contesto: il servizio risponde su
   ``http://<host>:<porta>/govpay-stampe-api``, per esempio
   ``http://<host>:8080/govpay-stampe-api/standard``. È questa la URL base da
   indicare ai componenti che lo chiamano.

3. Verificare l'avvio:

   .. code-block:: bash

      curl http://localhost:8080/govpay-stampe-api/actuator/health

Con il war la porta è quella di Tomcat: ``server.port`` non si applica.

Più istanze
-----------

Il servizio è senza stato: non ha base dati, non conserva i documenti prodotti
e non ha job pianificati. Si possono quindi avviare più istanze, su uno o più
host, dietro un bilanciatore senza affinità di sessione, per distribuire il
carico della generazione dei PDF o per alta affidabilità. Ogni istanza è
indipendente e si configura allo stesso modo; per il bilanciatore si usa come
controllo l'health check ``/actuator/health/readiness``.
