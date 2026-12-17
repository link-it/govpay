.. _componenti_fdr_configurazione:

Configurazione
==============

Le proprietà si impostano in un file ``application.properties`` esterno
(:ref:`componenti_fdr_dispiegamento`), da riga di comando
(``-D<proprietà>=<valore>``) o con le variabili d'ambiente equivalenti di Spring
Boot: punti e trattini diventano ``_`` e il nome va in maiuscolo, per esempio
``govpay.batch.page-size`` → ``GOVPAY_BATCH_PAGE_SIZE`` e
``scheduler.fdrAcquisitionJob.fixedDelayString`` →
``SCHEDULER_FDRACQUISITIONJOB_FIXEDDELAYSTRING``. Fanno eccezione le proprietà
``spring.datasource.hikari.connection-*`` (`Database`_). Con l'immagine Docker
si usano anche le variabili descritte in :ref:`componenti_fdr_docker`.

Configurazione in GovPay
------------------------

URL, autenticazione e timeout del servizio FDR di pagoPA e del Giornale degli
Eventi non sono proprietà del batch: sono nei connettori di GovPay (tabella
``connettori``).

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - In GovPay
     - Effetto sul batch
   * - Acquisizione delle rendicontazioni del dominio
     - Il batch elabora solo i domini con ``domini.scarica_fr`` attivo.
   * - Connettore FR dell'intermediario
     - Connettore indicato in ``intermediari.cod_connettore_fr``, raggiunto
       dal dominio tramite la stazione: URL e credenziali dell'API
       ``organizations`` del servizio FDR di pagoPA.
   * - Connettore del Giornale degli Eventi
     - Connettore ``govpay_gde_api``, nelle Impostazioni della console: se è
       abilitato il batch invia gli eventi a ``<url>/eventi``. Quali eventi
       registrare, e con quali dati, dipende dalla configurazione del
       Giornale degli Eventi di GovPay.
   * - Base URL del batch
     - Proprietà ``it.govpay.batch.fdr.endpoint.url`` di ``govpay.properties``,
       usata dal core per avviare il batch e leggerne lo stato:
       ``http://<host>:<server.port>/api/batch`` con jar o container,
       ``http://<host>:<porta>/govpay-fdr-batch/api/batch`` con il war.
   * - Livelli di log
     - Riga ``log_level`` della tabella ``configurazione``, modificabile
       dalla console (`Logging`_).

Acquisizione da pagoPA
----------------------

.. list-table::
   :header-rows: 1
   :widths: 35 20 45

   * - Proprietà
     - Default
     - Descrizione
   * - ``govpay.batch.thread-pool-size``
     - ``5``
     - Domini elaborati in parallelo negli step headers, metadata e payments.
   * - ``govpay.batch.headers-chunk-size``
     - ``1``
     - Domini elaborati per transazione nello step headers.
   * - ``govpay.batch.metadata-chunk-size``
     - ``100``
     - Flussi elaborati per transazione nello step metadata.
   * - ``govpay.batch.payments-chunk-size``
     - ``50``
     - Flussi elaborati per transazione nello step payments.
   * - ``govpay.batch.page-size``
     - ``1000``
     - Elementi per pagina nelle richieste paginate a pagoPA.
   * - ``govpay.batch.max-retries``
     - ``3``
     - Tentativi complessivi di una chiamata a pagoPA che fallisce per errore
       HTTP o di rete, con attesa crescente tra un tentativo e l'altro (2 s,
       4 s, ..., al massimo 10 s).
   * - ``govpay.batch.published-gt-max-age-days``
     - ``30``
     - Età massima, in giorni, del parametro ``publishedGt`` accettata da
       pagoPA, che oltre risponde 400 ``FDR-1000``.
   * - ``govpay.batch.published-gt-stale-strategy``
     - ``ALL``
     - Se la data dell'ultimo flusso acquisito per un dominio è più vecchia
       del limite: ``ALL`` non invia ``publishedGt`` e recupera tutti i flussi
       pubblicati; ``CLAMP`` la riporta a oggi meno
       ``published-gt-max-age-days``.
   * - ``govpay.batch.skip-limit``
     - ``10``
     - Letta ma non usata: lo step headers salta ogni dominio in errore senza
       limite.
   * - ``scheduler.fdrAcquisitionJob.fixedDelayString``
     - ``7200000``
     - Intervallo tra la fine di un'esecuzione e l'avvio della successiva, in
       ms (2 ore).
   * - ``scheduler.initialDelayString``
     - ``1``
     - Ritardo della prima esecuzione dopo l'avvio, in ms.
   * - ``govpay.batch.enabled``
     - ``true``
     - Con ``false`` lo scheduler interno non avvia il job, e all'avvio il log
       lo segnala; restano disponibili l'avvio via REST e il profilo
       ``cron``, sul quale non ha effetto.

Acquisizione da file system
---------------------------

Canale di emergenza, disabilitato di default, descritto in
:ref:`componenti_fdr_esecuzione`.

.. list-table::
   :header-rows: 1
   :widths: 35 20 45

   * - Proprietà
     - Default
     - Descrizione
   * - ``govpay.fdr.input.enabled``
     - ``false``
     - Aggiunge al job lo step di acquisizione da file system.
   * - ``govpay.fdr.input.dir``
     - \-
     - Directory da cui leggere i flussi; se non è impostata o non esiste lo
       step non fa nulla.
   * - ``govpay.fdr.input.processed-dir``
     - ``<dir>/processed``
     - Destinazione dei file acquisiti o già presenti in ``fr``.
   * - ``govpay.fdr.input.error-dir``
     - ``<dir>/error``
     - Destinazione dei file scartati, con un ``.error.txt`` che ne spiega il
       motivo.
   * - ``govpay.fdr.input.extension``
     - ``.json,.xml``
     - Estensioni dei file da acquisire, separate da virgola, senza
       distinzione fra maiuscole e minuscole. I file ``.xml`` sono letti come
       tracciato ``ctFlussoRiversamento``, tutti gli altri come JSON.
   * - ``govpay.fdr.input.xml.validate``
     - ``true``
     - Valida i file XML su ``FlussoRiversamento_1_0_4.xsd``; da disattivare
       solo per acquisire file che non rispettano lo schema.
   * - ``govpay.fdr.input.max-files-per-run``
     - ``1000``
     - File elaborati al massimo in un'esecuzione del job.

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
       e nel tag ``nodo`` delle metriche e usato per prendere in carico i
       file: deve essere diverso su ogni nodo e valido come parte del nome di
       un file.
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
       ``false``, i job sono avviati dallo scheduler o dal profilo ``cron``.
   * - ``spring.profiles.active``
     - ``default``
     - ``cron`` per eseguire il job una volta e terminare.
   * - ``server.port``
     - ``8080`` (``10001`` nel container)
     - Porta HTTP dell'API REST del batch e degli endpoint actuator (solo jar
       e container).
   * - ``spring.application.name``
     - ``govpay-fdr-batch``
     - Nome dell'applicazione nei log.
   * - ``spring.main.banner-mode``
     - ``off``
     - Banner di Spring Boot all'avvio.
   * - ``spring.jackson.default-property-inclusion``
     - ``non_null``
     - Esclude i campi nulli dal JSON.
   * - ``spring.jackson.time-zone``
     - ``Europe/Rome``
     - Fuso orario dell'applicazione, delle date verso pagoPA e degli eventi
       GDE.

.. note::

   La Base URL proposta dall'installer di GovPay usa la porta ``10005``,
   diversa sia dal default del jar (``8080``) sia da quello del container
   (``10001``): impostare ``server.port`` di conseguenza oppure correggere la
   Base URL in GovPay.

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
   * - ``spring.jpa.database-platform``, ``spring.jpa.properties.hibernate.dialect``
     - dedotto dal driver
     - Dialetto Hibernate.
   * - ``spring.jpa.hibernate.ddl-auto``
     - ``none``
     - Gestione dello schema: lasciare ``none`` o ``validate``, lo schema è di
       GovPay.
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
       ``REPEATABLE-READ``; con ``spring.datasource.jndi-name`` vale quello
       del datasource dell'application server.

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
     - File di log; nel container ``/var/log/govpay-fdr/govpay-fdr.log``.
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
   * - ``govpay.logging.livelli-dinamici.ritardo-iniziale``
     - ``60s``
     - Ritardo della prima rilettura dopo quella di avvio.
   * - ``govpay.logging.livelli-dinamici.logger-gestiti[0]``
     - ``it.govpay``
     - Prefissi dei logger modificabili da database.
   * - ``govpay.logging.tracciatura.enabled``
     - ``true``
     - Transaction id e correlation id nelle richieste HTTP e nelle chiamate
       in uscita.
   * - ``govpay.logging.tracciatura.correlation-inbound-headers``
     - ``X-Correlation-ID,X-Request-ID``
     - Header letti in ingresso per il correlation id, in ordine di
       precedenza.

Ogni esecuzione del job ha un transaction id nuovo; il correlation id è quello
della richiesta di avvio manuale, oppure è generato per gli avvii schedulati.
Le altre proprietà ``govpay.logging.tracciatura.*`` sono descritte nel
`README di govpay-common <https://github.com/link-it/govpay-common#configurazione>`__.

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
     - ``govpay-fdr-batch``
     - Tag che identifica il servizio nelle metriche.
   * - ``govpay.metrics.batch.enabled``
     - ``true``
     - Metriche di esecuzione dei job ``govpay_batch_*``
       (:ref:`componenti_fdr_esecuzione`).
   * - ``govpay.metrics.batch.tag-nodo``
     - ``true``
     - Tag ``nodo`` con il cluster-id su tutte le metriche.
   * - ``govpay.metrics.enabled``
     - ``false``
     - Metriche aggiuntive sulle chiamate ai servizi esterni e sui tempi delle
       richieste (``govpay.external.service.duration``, ``govpay.api.*``).

L'endpoint ``loggers``, che cambia i livelli di log a caldo, non è esposto di
default perché il servizio non ha autenticazione. Va abilitato solo insieme a
una porta dedicata non raggiungibile dall'esterno, per esempio
``management.server.port=9090`` e
``management.endpoints.web.exposure.include=health,info,metrics,prometheus,loggers``.
In alternativa i livelli si cambiano dalla console, tramite la tabella
``configurazione``.
