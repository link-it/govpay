.. _componenti_maggioli_configurazione:

Configurazione
==============

Le proprietà si impostano in un file ``application.properties`` esterno
(:ref:`componenti_maggioli_dispiegamento`), da riga di comando
(``-D<proprietà>=<valore>``) o con le variabili d'ambiente equivalenti di Spring
Boot, per esempio ``govpay.batch.thread-pool-size`` →
``GOVPAY_BATCH_THREADPOOLSIZE`` e
``scheduler.maggioliJppaNotificationJob.fixedDelayString`` →
``SCHEDULER_MAGGIOLIJPPANOTIFICATIONJOB_FIXEDDELAYSTRING``. Con l'immagine
Docker si usano anche le variabili descritte in
:ref:`componenti_maggioli_docker`.

URL e credenziali del gateway Maggioli non sono proprietà del batch: sono nel
connettore Maggioli JPPA del dominio, in GovPay (`Connettore Maggioli JPPA`_).

Configurazione in GovPay
------------------------

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Cosa
     - Dove e come
   * - Connettore Maggioli JPPA
     - Per ogni dominio da notificare, dalla console: URL del gateway,
       credenziali, abilitazione e invio del tracciato di esito
       (:ref:`govpay_configurazione_connettori_jppa`). È salvato nelle tabelle
       ``jppa_config`` e ``connettori``.
   * - Base URL del batch
     - Proprietà ``it.govpay.batch.maggioli.endpoint.url`` di
       ``govpay.properties``, usata da GovPay per avviare il batch e leggerne
       lo stato (:ref:`inst_componenti_aggiuntivi`). È la URL dell'API REST del
       batch, con ``/api/batch``:

       - jar: ``http://<host>:10007/api/batch``, con ``server.port=10007``
         (default dell'installer);
       - container: ``http://<host>:10001/api/batch``;
       - war: ``http://<host>:<porta>/govpay-maggioli-jppa/api/batch``.

       I timeout si impostano con
       ``it.govpay.batch.maggioli.endpoint.connectionTimeout`` (default
       ``5000``), ``readTimeout`` (``30000``) e ``connectionRequestTimeout``
       (``5000``), in millisecondi.
   * - Giornale degli Eventi
     - Servizio **Giornale degli Eventi**, nelle Impostazioni della console
       (:ref:`utente_impostazioni`): se il connettore è abilitato, il batch vi
       invia gli eventi di login e di notifica, con il componente **API
       Maggioli JPPA**.
   * - Server di posta
     - **Comunicazioni Mail**, nelle Impostazioni della console (riga
       ``mail_batch`` della tabella ``configurazione``): serve solo per
       spedire il tracciato di esito.
   * - Livelli di log
     - Le modifiche ai livelli di log fatte dalla console (riga ``log_level``
       della tabella ``configurazione``) raggiungono il batch entro
       l'intervallo di refresh, senza riavvio (`Logging`_).

Elaborazione
------------

.. list-table::
   :header-rows: 1
   :widths: 35 20 45

   * - Proprietà
     - Default
     - Descrizione
   * - ``govpay.batch.thread-pool-size``
     - ``5``
     - Thread per l'elaborazione parallela: domini letti in parallelo nello
       step 2 e partizioni, un dominio ciascuna, elaborate in parallelo nello
       step 3.
   * - ``govpay.batch.chunk-size``
     - ``100``
     - Elementi per transazione negli step 2 (domini) e 3 (ricevute).
   * - ``govpay.batch.max-retries``
     - ``5``
     - Tentativi per una notifica che fallisce con errore di rete o HTTP
       diverso da 400, con attesa crescente da 2 a 10 secondi.
   * - ``scheduler.maggioliJppaNotificationJob.fixedDelayString``
     - ``600000`` (``7200000`` nel container)
     - Intervallo tra la fine di un'esecuzione e l'avvio della successiva, in
       ms: 10 minuti, 120 minuti nel container.
   * - ``scheduler.initialDelayString``
     - ``1``
     - Ritardo della prima esecuzione dopo l'avvio, in ms.

Esecuzione e cluster
--------------------

.. list-table::
   :header-rows: 1
   :widths: 35 20 45

   * - Proprietà
     - Default
     - Descrizione
   * - ``govpay.batch.enabled``
     - ``true``
     - Con ``false`` lo scheduler interno non avvia il job (all'avvio il log lo
       segnala); l'API REST e il profilo ``cron`` restano disponibili. Nel
       profilo ``cron`` non ha effetto.
   * - ``govpay.batch.cluster-id``
     - ``GovPay-Maggioli-JPPA-Batch``
     - Identificativo del nodo, registrato nelle esecuzioni e negli eventi del
       GDE; nel container è l'indirizzo IP.
   * - ``govpay.batch.stale-threshold-minutes``
     - ``120``
     - Minuti senza aggiornamenti dopo cui un'esecuzione in corso è
       considerata bloccata e può essere superata.
   * - ``govpay.batch.time-zone``
     - ``Europe/Rome``
     - Fuso orario della JVM e dei calcoli sulle esecuzioni.
   * - ``govpay.batch.job-repository.jdbc.enabled``
     - ``true``
     - Metadati Spring Batch su database; senza, il coordinamento tra nodi non
       funziona.
   * - ``spring.batch.job.enabled``
     - ``false``
     - Avvio automatico dei job da parte di Spring Boot: resta ``false``, il
       job è avviato dallo scheduler o dal profilo ``cron``.
   * - ``spring.profiles.active``
     - ``default``
     - ``cron`` per eseguire il job una volta e terminare
       (:ref:`componenti_maggioli_esecuzione`).
   * - ``server.port``
     - ``8080`` (``10001`` nel container)
     - Porta HTTP dell'API REST del batch e degli endpoint actuator (solo jar
       e container).
   * - ``spring.main.web-application-type``
     - ``servlet`` (``none`` nel container con il profilo ``cron``)
     - ``none`` non avvia il server HTTP.
   * - ``spring.application.name``
     - ``govpay-maggioli-jppa-batch``
     - Nome dell'applicazione nei log.
   * - ``spring.main.banner-mode``
     - ``off``
     - Banner di Spring Boot all'avvio.
   * - ``spring.jackson.default-property-inclusion``
     - ``non_null``
     - Esclude i campi nulli dal JSON.
   * - ``spring.jackson.time-zone``
     - ``Europe/Rome``
     - Fuso orario delle date nel JSON.

Connettore Maggioli JPPA
------------------------

Per ogni dominio la riga di ``jppa_config`` indica il codice del connettore
(``cod_connettore``), le cui proprietà sono nella tabella ``connettori`` di
GovPay e si gestiscono dalla console
(:ref:`govpay_configurazione_connettori_jppa`).

.. list-table::
   :header-rows: 1
   :widths: 35 20 45

   * - Proprietà del connettore
     - Default
     - Descrizione
   * - ``URL``
     - \-
     - URL base dell'API Maggioli, a cui si aggiungono ``/rest/login`` e
       ``/rest/notifiche/v2/pagamenti``.
   * - ``HTTPUSER``
     - \-
     - Utente inviato nel corpo della chiamata di login.
   * - ``HTTPPASSW``
     - \-
     - Password inviata nel corpo della chiamata di login.
   * - ``TIPOSSL``, ``SSLTYPE``, ``SSLKSTYPE``, ``SSLKSLOCATION``,
       ``SSLKSPASSWD``, ``SSLPKEYPASSWD``, ``SSLTSTYPE``, ``SSLTSLOCATION``,
       ``SSLTSPASSWD``
     - \-
     - Configurazione TLS: keystore e truststore.
   * - ``CONNECTION_TIMEOUT``, ``READ_TIMEOUT``
     - ``5000``, ``30000``
     - Timeout delle chiamate, in ms.
   * - ``INVIA_TRACCIATO_ESITO``
     - ``false``
     - Produce il tracciato di esito (ZIP con un CSV) e lo spedisce per email.
   * - ``FILE_SYSTEM_PATH``
     - ``/tmp``
     - Directory in cui scrivere lo ZIP, creata se manca.
   * - ``EMAIL_INDIRIZZO``
     - \-
     - Destinatari del tracciato, separati da virgola: il primo in ``To``, gli
       altri in ``Cc``.
   * - ``EMAIL_ALLEGATO``
     - ``false``
     - Allega lo ZIP all'email; altrimenti l'email contiene solo il
       riepilogo.
   * - ``EMAIL_SUBJECT``
     - ``Pagamenti inviati al servizio Maggioli JPPA al <data ultima RT>``
     - Oggetto dell'email.

L'autenticazione HTTP Basic eventualmente configurata nel connettore non viene
usata: il batch la sostituisce con il login e il token Bearer. L'email parte
solo se l'invio è configurato nelle Comunicazioni Mail di GovPay. Un dominio
senza connettore è saltato con un avviso nel log.

Client HTTP e GDE
-----------------

.. list-table::
   :header-rows: 1
   :widths: 35 20 45

   * - Proprietà
     - Default
     - Descrizione
   * - ``govpay.client.cache.enabled``
     - ``false``
     - Carica i connettori all'avvio e li tiene in cache; la cache si svuota
       con ``GET /api/batch/cache/clear``.
   * - ``govpay.client.async.core-pool-size``
     - ``10``
     - Thread minimi per l'invio asincrono degli eventi al GDE.
   * - ``govpay.client.async.max-pool-size``
     - ``50``
     - Thread massimi per l'invio asincrono degli eventi al GDE.
   * - ``govpay.client.async.queue-capacity``
     - ``100``
     - Eventi in coda in attesa di invio.
   * - ``govpay.client.async.thread-name-prefix``
     - ``async-http-``
     - Prefisso dei thread di invio.

La URL del GDE non è una proprietà del batch: è quella del connettore del
servizio Giornale degli Eventi configurato in GovPay (:ref:`componenti_gde`).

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
     - URL JDBC del database di GovPay. Obbligatoria con il jar.
   * - ``spring.datasource.jndi-name``
     - \-
     - Nome JNDI del datasource, per il war su application server; se
       impostata, le altre proprietà ``spring.datasource.*`` sono ignorate.
   * - ``spring.datasource.username``
     - \-
     - Utente del database.
   * - ``spring.datasource.password``
     - \-
     - Password del database.
   * - ``spring.datasource.driver-class-name``
     - dedotto dall'URL
     - Classe del driver JDBC.
   * - ``spring.jpa.database-platform``
     - dedotto dal driver
     - Dialetto Hibernate.
   * - ``spring.jpa.properties.hibernate.dialect``
     - dedotto dal driver
     - Dialetto Hibernate.
   * - ``spring.jpa.hibernate.ddl-auto``
     - ``validate``
     - All'avvio Hibernate verifica che le tabelle mappate esistano con le
       colonne attese, senza modificarle.
   * - ``spring.jpa.properties.hibernate.type.preferred_instant_jdbc_type``
     - ``TIMESTAMP``
     - Le date (``data_ultima_rt``, ``data_msg_ricevuta``) sono colonne senza
       fuso orario: si leggono e scrivono in ora locale, come fa il core. Non
       va cambiata.
   * - ``spring.datasource.hikari.minimum-idle``
     - ``10`` (``2`` nel container)
     - Connessioni minime inattive del pool.
   * - ``spring.datasource.hikari.maximum-pool-size``
     - ``10``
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
       ``REPEATABLE-READ``; con ``spring.datasource.jndi-name`` vale quello del
       datasource dell'application server.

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

   # MySQL / MariaDB
   spring.datasource.url=jdbc:mysql://dbhost:3306/govpay

   # Oracle, con service name
   spring.datasource.url=jdbc:oracle:thin:@//dbhost:1521/GOVPAY

   # SQL Server
   spring.datasource.url=jdbc:sqlserver://dbhost:1433;databaseName=govpay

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
     - File di log; nel container
       ``/var/log/govpay-maggioli-jppa/govpay-maggioli-jppa.log``.
   * - ``logging.level.it.govpay``
     - ``INFO``
     - Livello di log dei package GovPay.
   * - ``logging.pattern.level``
     - ``%5p [%X{transactionId:-},%X{correlationId:-}]``
     - Aggiunge a ogni riga transaction id e correlation id dell'esecuzione: il
       correlation id è quello della richiesta di avvio manuale, oppure
       generato per gli avvii schedulati.
   * - ``govpay.logging.tracciatura.enabled``
     - ``true``
     - Transaction id e correlation id nei log e nelle chiamate in uscita.
   * - ``govpay.logging.livelli-dinamici.enabled``
     - ``true``
     - Livelli di log letti dalla riga ``log_level`` della tabella
       ``configurazione``.
   * - ``govpay.logging.livelli-dinamici.intervallo-refresh``
     - ``60s`` (variabile ``LOG_LEVEL_REFRESH_INTERVAL``)
     - Intervallo di rilettura dei livelli dal database; ``0`` li legge solo
       all'avvio.
   * - ``govpay.logging.livelli-dinamici.logger-gestiti[0]``
     - ``it.govpay``
     - Prefissi dei logger modificabili da database.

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
   * - ``management.endpoints.web.base-path``
     - ``/actuator``
     - Base path degli endpoint actuator.
   * - ``management.endpoints.web.exposure.include``
     - ``health,info,metrics,prometheus``
     - Endpoint actuator esposti (variabile ``MANAGEMENT_ENDPOINTS``).
   * - ``management.endpoint.health.show-details``
     - ``when_authorized``
     - Dettagli dell'health: il servizio non ha autenticazione, quindi
       restituisce solo lo stato.
   * - ``management.health.db.enabled``
     - ``true``
     - Include la connessione al database nell'health.
   * - ``management.metrics.tags.application``
     - ``govpay-maggioli-jppa-batch``
     - Tag che identifica il servizio nelle metriche.

L'endpoint ``loggers``, che cambia i livelli di log a caldo, non è esposto di
default perché il servizio non ha autenticazione. Va abilitato solo insieme a
una porta dedicata non raggiungibile dall'esterno, per esempio
``management.server.port=9090`` e
``management.endpoints.web.exposure.include=health,info,metrics,prometheus,loggers``.
In alternativa i livelli si cambiano dalla console, tramite la tabella
``configurazione``.
