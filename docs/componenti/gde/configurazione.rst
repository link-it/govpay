.. _componenti_gde_configurazione:

Configurazione
==============

Le proprietà si impostano in un file ``application.properties`` esterno
(:ref:`componenti_gde_dispiegamento`), da riga di comando
(``-D<proprietà>=<valore>``) o con le variabili d'ambiente equivalenti di Spring
Boot, per esempio ``spring.datasource.url`` → ``SPRING_DATASOURCE_URL``. Con
l'immagine Docker si usano le variabili descritte in :ref:`componenti_gde_docker`.

Configurazione in GovPay
------------------------

I componenti che scrivono eventi ricevono la URL del GDE dal connettore del
servizio **Giornale degli Eventi**, nelle Impostazioni della console
(:ref:`govpay_console`). La URL è la base del servizio, senza ``/eventi``:

- jar o container: ``http://<host>:10002``;
- war su application server: ``http://<host>:<porta>/govpay-gde-api``.

Database
--------

.. list-table::
   :header-rows: 1
   :widths: 35 20 45

   * - Proprietà
     - Default
     - Descrizione
   * - ``spring.datasource.url``
     - \-
     - URL JDBC del database di GovPay. Obbligatoria, in alternativa a
       ``spring.datasource.jndiName``.
   * - ``spring.datasource.jndiName``
     - \-
     - Nome JNDI del datasource, per il war su application server.
   * - ``spring.datasource.username``
     - \-
     - Utente del database.
   * - ``spring.datasource.password``
     - \-
     - Password del database.
   * - ``spring.datasource.driverClassName``
     - dedotto dall'URL
     - Classe del driver JDBC.
   * - ``spring.jpa.mapping-resources``
     - \-
     - Mapping ORM del database, obbligatorio: ``META-INF/orm-postgres.xml``,
       ``orm-mysql.xml``, ``orm-oracle.xml``, ``orm-sqlserver.xml`` o
       ``orm-hsql.xml``.
   * - ``spring.jpa.hibernate.ddl-auto``
     - ``none``
     - Gestione dello schema: lasciare ``none`` o ``validate``, lo schema è di
       GovPay.
   * - ``spring.jpa.properties.hibernate.jdbc.time_zone``
     - ``Europe/Rome``
     - Fuso orario delle date scritte su database.
   * - ``spring.datasource.hikari.minimum-idle``
     - ``10`` (``2`` nel container)
     - Connessioni minime inattive del pool.
   * - ``spring.datasource.hikari.maximum-pool-size``
     - ``10`` (``5`` nel container)
     - Connessioni massime del pool.
   * - ``spring.datasource.hikari.connection-timeout``
     - ``30000`` (``20000`` nel container)
     - Attesa massima di una connessione, in ms.
   * - ``spring.datasource.hikari.idle-timeout``
     - ``600000`` (``10000`` nel container)
     - Tempo dopo cui una connessione inattiva viene chiusa, in ms.
   * - ``spring.datasource.hikari.max-lifetime``
     - ``1800000`` (``600000`` nel container)
     - Durata massima di una connessione, in ms.
   * - ``spring.datasource.hikari.transaction-isolation``
     - ``TRANSACTION_READ_COMMITTED``
     - Isolamento delle transazioni, lo stesso del core GovPay. Senza questa
       proprietà vale il default del database, che su MySQL è
       ``REPEATABLE-READ``.

Le proprietà ``spring.datasource.hikari.*`` valgono per il jar e per il
container; con il war il pool è quello del datasource dell'application server.

.. warning::

   Come variabile d'ambiente, le proprietà ``spring.datasource.hikari.connection-*``
   si scrivono **senza** il trattino basso dopo ``CONNECTION``:
   ``SPRING_DATASOURCE_HIKARI_CONNECTIONTIMEOUT``, non
   ``SPRING_DATASOURCE_HIKARI_CONNECTION_TIMEOUT``. Con il trattino basso
   l'avvio fallisce con ``The configuration of the pool is sealed once
   started``.

Esempi di connessione:

.. code-block:: properties

   # PostgreSQL
   spring.datasource.url=jdbc:postgresql://dbhost:5432/govpay
   spring.jpa.mapping-resources=META-INF/orm-postgres.xml

   # MySQL / MariaDB
   spring.datasource.url=jdbc:mysql://dbhost:3306/govpay
   spring.jpa.mapping-resources=META-INF/orm-mysql.xml

   # Oracle, con service name
   spring.datasource.url=jdbc:oracle:thin:@//dbhost:1521/GOVPAY
   spring.jpa.mapping-resources=META-INF/orm-oracle.xml

   # SQL Server
   spring.datasource.url=jdbc:sqlserver://dbhost:1433;databaseName=govpay
   spring.jpa.mapping-resources=META-INF/orm-sqlserver.xml

Server e API
------------

.. list-table::
   :header-rows: 1
   :widths: 35 20 45

   * - Proprietà
     - Default
     - Descrizione
   * - ``server.port``
     - ``8080`` (``10002`` nel container)
     - Porta HTTP del servizio (solo jar e container).
   * - ``spring.mvc.servlet.path``
     - ``/``
     - Base path delle API.
   * - ``gde.time-zone``
     - ``Europe/Rome``
     - Fuso orario usato per le date degli eventi.
   * - ``spring.mvc.date-format``
     - ``yyyy-MM-dd``
     - Formato delle date nei parametri.
   * - ``spring.mvc.datetime-format``
     - ``yyyy-MM-dd'T'HH:mm:ssZZZ``
     - Formato di data e ora nei parametri.

Logging
-------

.. list-table::
   :header-rows: 1
   :widths: 35 20 45

   * - Proprietà
     - Default
     - Descrizione
   * - ``logging.file.name``
     - \- (solo console)
     - File di log; nel container ``/var/log/govpay-gde/govpay-gde-api.log``.
   * - ``logging.level.it.govpay``
     - ``INFO``
     - Livello di log dei package GovPay.
   * - ``logging.pattern.level``
     - ``%5p [%X{transactionId:-},%X{correlationId:-}]``
     - Aggiunge a ogni riga transaction id e correlation id.

Il correlation id è letto dall'header ``X-Correlation-ID`` o ``X-Request-ID``
della richiesta, o generato se manca, ed è restituito in risposta insieme al
transaction id (``X-Transaction-ID``): un evento è così correlabile ai log del
componente che lo ha inviato.

Monitoraggio
------------

.. list-table::
   :header-rows: 1
   :widths: 35 20 45

   * - Proprietà
     - Default
     - Descrizione
   * - ``management.server.port``
     - porta del servizio
     - Porta dedicata agli endpoint actuator.
   * - ``management.endpoints.web.exposure.include``
     - ``health,prometheus``
     - Endpoint actuator esposti (variabile ``MANAGEMENT_ENDPOINTS``).
   * - ``management.metrics.distribution.slo.http.server.requests``
     - ``100ms,500ms,1s,2s,5s``
     - Soglie di latenza delle metriche, compresa quella SLA pagoPA di 2s.
   * - ``management.metrics.tags.application``
     - ``govpay-gde-api``
     - Tag che identifica il servizio nelle metriche.

.. code-block:: bash

   curl http://localhost:10002/actuator/health       # stato, usato dalle probe dei container
   curl http://localhost:10002/actuator/prometheus   # metriche in formato Prometheus

L'endpoint ``loggers``, che cambia i livelli di log a caldo, non è esposto di
default perché il servizio non ha autenticazione. Va abilitato solo insieme a
una porta dedicata non raggiungibile dall'esterno, per esempio
``management.server.port=9090`` e
``management.endpoints.web.exposure.include=health,prometheus,loggers``.
