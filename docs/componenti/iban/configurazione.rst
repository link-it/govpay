.. _componenti_iban_configurazione:

Configurazione
==============

Le proprietà si impostano in un file ``application.properties`` esterno
(:ref:`componenti_iban_dispiegamento`), da riga di comando
(``-D<proprietà>=<valore>``) o con le variabili d'ambiente equivalenti di Spring
Boot, per esempio ``govpay.report.dir`` → ``GOVPAY_REPORT_DIR``,
``govpay.batch.thread-pool-size`` → ``GOVPAY_BATCH_THREADPOOLSIZE``,
``scheduler.ibanCheckJob.fixedDelayString`` →
``SCHEDULER_IBANCHECKJOB_FIXEDDELAYSTRING``. Fanno eccezione le proprietà
``spring.datasource.hikari.connection-*`` (`Database`_). Con l'immagine Docker
si usano anche le variabili descritte in :ref:`componenti_iban_docker`.

Configurazione in GovPay
------------------------

URL e autenticazione dell'API di pagoPA e del Giornale degli Eventi non sono
proprietà del batch: si leggono dai connettori di GovPay.

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Dove
     - Cosa
   * - Intermediario, connettore **Servizio Backoffice EC**
       (:ref:`govpay_configurazione_intermediari`)
     - URL dell'API di backoffice pagoPA per gli Enti Creditori,
       ``Ocp-Apim-Subscription-Key`` ed eventuale autenticazione. Il batch
       verifica solo gli intermediari che hanno questo connettore (campo
       ``cod_connettore_backoffice_ec`` della tabella ``intermediari``).
   * - Impostazioni, **Servizio Giornale Degli Eventi**
       (:ref:`utente_impostazioni`)
     - URL del GDE (connettore ``govpay_gde_api``). Gli eventi sono inviati
       solo se il connettore è abilitato.
   * - Impostazioni, **Comunicazioni Mail**, server di posta
     - Server SMTP usato per inviare i report (riga ``mail_batch`` della
       tabella ``configurazione``). Deve essere abilitato.
   * - Riga ``log_level`` della tabella ``configurazione``
     - Livelli di log modificati dalla console: raggiungono il batch entro
       l'intervallo di refresh, senza riavvio (`Logging`_).
   * - ``govpay.properties``, proprietà ``it.govpay.batch.iban.endpoint.url``
     - URL dell'API REST del batch, con ``/api/batch`` finale
       (:ref:`inst_componenti_aggiuntivi`): ``http://<host>:<porta>/api/batch``
       per jar e container, ``http://<host>:<porta>/govpay-iban-batch/api/batch``
       per il war.

I client verso pagoPA sono creati alla prima chiamata e restano in memoria:
dopo aver modificato il connettore di un intermediario, svuotarli con
``GET /api/batch/cache/clear`` (:ref:`componenti_iban_esecuzione`) o riavviare
il batch.

Job e scheduler
---------------

.. list-table::
   :header-rows: 1
   :widths: 35 20 45

   * - Proprietà
     - Default
     - Descrizione
   * - ``scheduler.ibanCheckJob.fixedDelayString``
     - ``7200000``
     - Intervallo tra la fine di un'esecuzione e l'avvio della successiva, in
       ms (2 ore).
   * - ``scheduler.initialDelayString``
     - ``1``
     - Ritardo della prima esecuzione dopo l'avvio, in ms.
   * - ``govpay.batch.enabled``
     - ``true``
     - Con ``false`` lo scheduler interno non avvia il job (all'avvio il log
       lo segnala); l'avvio via REST e il profilo ``cron`` restano
       disponibili. Nel profilo ``cron`` non ha effetto.
   * - ``govpay.batch.thread-pool-size``
     - ``5``
     - Intermediari elaborati in parallelo negli step partizionati.
   * - ``govpay.batch.check-iban-chunk-size``
     - ``1``
     - IBAN elaborati per transazione.
   * - ``govpay.batch.ec-sync-chunk-size``
     - ``50``
     - Enti Creditori elaborati per transazione.
   * - ``govpay.batch.page-size``
     - ``100``
     - Elementi per pagina chiesti all'API di pagoPA, che ne accetta al
       massimo 100.

Le chiamate a pagoPA non vengono ritentate: se la lettura di un intermediario
fallisce, la sua partizione fallisce e i dati vengono ripresi all'esecuzione
successiva.

Report e notifica via mail
--------------------------

.. list-table::
   :header-rows: 1
   :widths: 35 20 45

   * - Proprietà
     - Default
     - Descrizione
   * - ``govpay.report.dir``
     - ``/tmp``
     - Directory dei report CSV; deve esistere ed essere scrivibile.
   * - ``govpay.report.invia_mail``
     - ``false``
     - Invia i report via mail a fine job.
   * - ``govpay.report.destinatario``
     - \-
     - Destinatari della mail, separati da virgola; obbligatoria con l'invio
       abilitato.
   * - ``govpay.report.oggetto``
     - ``Report Check IBAN``
     - Oggetto della mail.
   * - ``govpay.report.messaggio``
     - ``In allegato il report di verifica IBAN.``
     - Testo iniziale della mail, seguito dai conteggi per esito.

Il default ``/tmp`` va cambiato in produzione: i report non vengono cancellati
dal batch e, nel container, senza un volume si perdono al riavvio. Le
condizioni di invio della mail sono descritte in :ref:`componenti_iban_esecuzione`.

Esempio:

.. code-block:: properties

   govpay.report.dir=/var/govpay-iban/report
   govpay.report.invia_mail=true
   govpay.report.destinatario=operatore@ente.it,responsabile@ente.it

Esecuzione e cluster
--------------------

.. list-table::
   :header-rows: 1
   :widths: 35 20 45

   * - Proprietà
     - Default
     - Descrizione
   * - ``govpay.batch.cluster-id``
     - nome dell'host (nel container l'indirizzo IP)
     - Identificativo del nodo, registrato nelle esecuzioni, negli eventi GDE
       e nel tag ``nodo`` delle metriche: deve essere diverso su ogni nodo
       (:ref:`componenti_iban_dispiegamento`).
   * - ``govpay.batch.stale-threshold-minutes``
     - ``120``
     - Minuti senza aggiornamenti dopo cui un'esecuzione in corso è
       considerata bloccata e può essere superata.
   * - ``govpay.batch.job-repository.jdbc.enabled``
     - ``true``
     - Metadati Spring Batch su database; senza, il coordinamento tra nodi non
       funziona.
   * - ``spring.batch.job.enabled``
     - ``false``
     - Avvio automatico dei job da parte di Spring Boot: va lasciato a
       ``false``, il job è avviato dallo scheduler o dal profilo ``cron``.
   * - ``spring.profiles.active``
     - ``default``
     - ``cron`` per eseguire il job una volta e terminare.
   * - ``server.port``
     - ``8080`` (``10001`` nel container)
     - Porta HTTP dell'API REST del batch e degli endpoint actuator (solo jar
       e container).
   * - ``spring.application.name``
     - ``govpay-iban-batch``
     - Nome dell'applicazione nei log.
   * - ``spring.main.banner-mode``
     - ``off``
     - Banner di Spring Boot all'avvio.
   * - ``spring.jackson.default-property-inclusion``
     - ``non_null``
     - Esclude i campi nulli dal JSON.
   * - ``spring.jackson.time-zone``
     - ``Europe/Rome``
     - Fuso orario dell'applicazione, delle date salvate nelle cache e di
       quelle scambiate con pagoPA.

Connettori e client HTTP
------------------------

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
       ``spring.datasource.jndi-name``.
   * - ``spring.datasource.username``
     - \-
     - Utente del database.
   * - ``spring.datasource.password``
     - \-
     - Password del database.
   * - ``spring.datasource.jndi-name``
     - \-
     - Nome JNDI del datasource, per il war su application server; se
       impostata, le altre proprietà ``spring.datasource.*`` sono ignorate.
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
     - ``none``
     - Gestione dello schema: lasciare ``none`` o ``validate``, lo schema è di
       GovPay.
   * - ``spring.jpa.open-in-view``
     - ``false``
     - Sessione JPA limitata ai servizi, non estesa alle richieste REST.
   * - ``spring.datasource.hikari.minimum-idle``
     - ``10`` (``2`` nel container)
     - Connessioni minime inattive del pool.
   * - ``spring.datasource.hikari.maximum-pool-size``
     - ``10``
     - Connessioni massime del pool; con più intermediari in parallelo
       tenerla sopra ``govpay.batch.thread-pool-size``.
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
     - File di log; nel container ``/var/log/govpay-iban/govpay-iban.log``.
   * - ``logging.level.it.govpay``
     - ``INFO``
     - Livello di log dei package GovPay.
   * - ``logging.pattern.level``
     - ``%5p [%X{transactionId:-},%X{correlationId:-}]``
     - Aggiunge a ogni riga transaction id e correlation id dell'esecuzione.
   * - ``govpay.logging.livelli-dinamici.enabled``
     - ``true``
     - Livelli di log letti dalla riga ``log_level`` della tabella
       ``configurazione``.
   * - ``govpay.logging.livelli-dinamici.intervallo-refresh``
     - ``60s``
     - Intervallo di rilettura dei livelli dal database (variabile
       ``LOG_LEVEL_REFRESH_INTERVAL``); ``0`` li legge solo all'avvio.
   * - ``govpay.logging.livelli-dinamici.logger-gestiti[0]``
     - ``it.govpay``
     - Prefissi dei logger modificabili da database.

Ogni esecuzione del job ha un transaction id nuovo; il correlation id è quello
della richiesta di avvio manuale, oppure è generato per gli avvii schedulati.
Il profilo ``dev`` porta a ``DEBUG`` i log di ``it.govpay.iban.batch`` e di
Spring Batch.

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
     - ``govpay-iban-batch``
     - Tag che identifica il servizio nelle metriche.
   * - ``govpay.metrics.batch.enabled``
     - ``true``
     - Metriche di esecuzione del job ``govpay_batch_*``
       (:ref:`componenti_iban_esecuzione`).
   * - ``govpay.metrics.batch.tag-nodo``
     - ``true``
     - Tag ``nodo`` con il cluster-id su tutte le metriche.

L'endpoint ``loggers``, che cambia i livelli di log a caldo, non è esposto di
default perché il servizio non ha autenticazione. Va abilitato solo insieme a
una porta dedicata non raggiungibile dall'esterno, per esempio
``management.server.port=9090`` e
``management.endpoints.web.exposure.include=health,info,metrics,prometheus,loggers``.
In alternativa i livelli si cambiano dalla console, tramite la tabella
``configurazione``.
