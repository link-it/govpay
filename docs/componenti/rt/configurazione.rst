.. _componenti_rt_configurazione:

Configurazione
==============

Le proprietà si impostano in un file ``application.properties`` esterno
(:ref:`componenti_rt_dispiegamento`), da riga di comando
(``-D<proprietà>=<valore>``) o con le variabili d'ambiente equivalenti di Spring
Boot, per esempio ``govpay.batch.finestra-temporale`` →
``GOVPAY_BATCH_FINESTRATEMPORALE`` e ``scheduler.rtRetrieveJob.fixedDelayString``
→ ``SCHEDULER_RTRETRIEVEJOB_FIXEDDELAYSTRING``. Con l'immagine Docker si usano
anche le variabili descritte in :ref:`componenti_rt_docker`.

Configurazione in GovPay
------------------------

URL e autenticazione dell'API pagoPA e del Giornale degli Eventi non sono
proprietà del batch: il batch le legge dai connettori configurati in GovPay
(tabella ``connettori``).

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Configurazione
     - Uso
   * - Connettore Recupero RT dell'intermediario
     - URL e chiave di sottoscrizione dell'API pagoPA dei *receipts*. Il batch
       risale dal dominio alla stazione e all'intermediario e usa il connettore
       indicato da ``intermediari.cod_connettore_recupero_rt``: senza
       connettore la ricevuta del dominio non si recupera.
   * - Connettore del Giornale degli Eventi
     - URL del GDE (:ref:`componenti_gde_configurazione`). Se il connettore è
       disabilitato gli eventi non sono inviati.
   * - Utenza per il servizio paForNode
     - Utente e password con cui il batch si autentica in Basic sul servizio
       che riceve le ricevute (``govpay.auth.username`` e
       ``govpay.auth.password``).
   * - Livelli di log
     - Riga ``log_level`` della tabella ``configurazione``, modificabile dalla
       console: le modifiche raggiungono il batch entro l'intervallo di
       refresh, senza riavvio.
   * - Base URL del Batch Recupero RT
     - ``http://<host>:<porta>/api/batch``, usata da GovPay per avviare il
       batch e leggerne lo stato (:ref:`inst_componenti_aggiuntivi`).

Dopo una modifica dei connettori in GovPay la cache del batch si svuota con
``GET /api/batch/cache/clear`` (:ref:`componenti_rt_esecuzione`).

Recupero delle ricevute
-----------------------

.. list-table::
   :header-rows: 1
   :widths: 35 20 45

   * - Proprietà
     - Default
     - Descrizione
   * - ``govpay.batch.finestra-temporale``
     - ``90``
     - Giorni, dalla data della rendicontazione, entro cui il recupero
       automatico la considera. Le rendicontazioni più vecchie ancora da
       recuperare non sono più ritentate: il batch ne scrive il numero nel log.
   * - ``govpay.batch.recupero-puntuale.max-retries``
     - ``3``
     - Tentativi della chiamata a pagoPA nel recupero puntuale, con attesa
       crescente da 2 a 10 secondi, in caso di errore HTTP o di rete (per
       esempio ``429``).
   * - ``govpay.batch.recupero-puntuale.retention-giorni``
     - ``7``
     - Giorni dopo cui le richieste di recupero puntuale elaborate senza
       successo vengono cancellate.
   * - ``scheduler.rtRetrieveJob.fixedDelayString``
     - ``7200000``
     - Intervallo tra la fine di un'esecuzione e l'avvio della successiva, in
       ms (2 ore).
   * - ``scheduler.initialDelayString``
     - ``1``
     - Ritardo della prima esecuzione dopo l'avvio, in ms.

Invio delle ricevute a GovPay
-----------------------------

.. list-table::
   :header-rows: 1
   :widths: 35 20 45

   * - Proprietà
     - Default
     - Descrizione
   * - ``govpay.url``
     - ``http://localhost:8080/ws/``
     - URL del servizio SOAP paForNode di GovPay a cui inviare le ricevute
       (``paSendRTV2``); compare anche negli eventi del GDE.
   * - ``govpay.auth.username``
     - ``amministratore``
     - Utente per l'autenticazione Basic verso il servizio paForNode.
   * - ``govpay.auth.password``
     - \-
     - Password per l'autenticazione Basic verso il servizio paForNode.

Il servizio che riceve le ricevute è quello delle API pagoPA del core, sul
percorso ``/internal``:

.. code-block:: properties

   govpay.url=http://<host>:8080/govpay-api-pagopa/internal/PagamentiTelematiciCCPservice

L'autenticazione Basic è sempre inviata, anche con password vuota. Nel recupero
puntuale la richiesta porta anche l'header ``GOVPAY-ON-BEHALF-OF`` con il
principal dell'operatore che ha chiesto il recupero.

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
     - Con ``false`` lo scheduler interno non avvia il job (all'avvio il log
       lo segnala); l'avvio via REST e il profilo ``cron`` restano
       disponibili. Nel profilo ``cron`` non ha effetto.
   * - ``govpay.batch.cluster-id``
     - nome dell'host (nel container l'indirizzo IP)
     - Identificativo del nodo, registrato nelle esecuzioni, negli eventi del
       GDE e nel tag ``nodo`` delle metriche: deve essere diverso su ogni nodo
       (:ref:`componenti_rt_dispiegamento`).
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
     - Avvio automatico dei job da parte di Spring Boot: resta ``false``, i
       job sono avviati dallo scheduler o dal profilo ``cron``.
   * - ``spring.profiles.active``
     - ``default``
     - ``cron`` per eseguire ``rtRetrieveJob`` una volta e terminare
       (:ref:`componenti_rt_esecuzione`).
   * - ``server.port``
     - ``8080`` (``10001`` nel container)
     - Porta HTTP dell'API REST del batch e degli endpoint actuator (solo jar
       e container).
   * - ``spring.application.name``
     - ``govpay-rt-batch``
     - Nome dell'applicazione nei log.
   * - ``spring.main.banner-mode``
     - ``off``
     - Banner di Spring Boot all'avvio.
   * - ``spring.jackson.default-property-inclusion``
     - ``non_null``
     - Esclude i campi nulli dal JSON.
   * - ``spring.jackson.time-zone``
     - ``Europe/Rome``
     - Fuso orario dell'applicazione e delle date scambiate con pagoPA.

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

I client verso pagoPA sono creati una volta per connettore e riusati: dopo una
modifica del connettore in GovPay si svuotano con ``GET /api/batch/cache/clear``,
anche con ``govpay.client.cache.enabled=false``.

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
   * - ``spring.datasource.jndi-name``
     - \-
     - Nome JNDI del datasource, al posto di URL e credenziali, per il war su
       application server.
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
     - Isolamento delle transazioni, lo stesso del core GovPay. Valori:
       ``TRANSACTION_READ_UNCOMMITTED``, ``TRANSACTION_READ_COMMITTED``,
       ``TRANSACTION_REPEATABLE_READ``, ``TRANSACTION_SERIALIZABLE``. Senza
       questa proprietà vale il default del database, che su MySQL è
       ``REPEATABLE-READ``.

Le proprietà ``spring.datasource.hikari.*`` valgono per il jar e per il
container; con il war il pool, e quindi anche l'isolamento delle transazioni,
è quello del datasource dell'application server.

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
     - File di log; nel container ``/var/log/govpay-rt/govpay-rt.log``.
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
     - ``60s`` (variabile ``LOG_LEVEL_REFRESH_INTERVAL``)
     - Intervallo di rilettura dei livelli dal database; ``0`` li legge solo
       all'avvio.
   * - ``govpay.logging.livelli-dinamici.logger-gestiti[0]``
     - ``it.govpay``
     - Prefissi dei logger modificabili da database.

Per un batch l'unità di lavoro è l'esecuzione del job: ogni esecuzione ha un
transaction id nuovo; il correlation id è quello della richiesta di avvio
manuale via REST, oppure generato per gli avvii schedulati, ed è registrato nei
metadati dell'esecuzione.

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
     - ``govpay-rt-batch``
     - Tag che identifica il servizio nelle metriche.
   * - ``govpay.metrics.batch.enabled``
     - ``true``
     - Metriche di esecuzione dei job ``govpay_batch_*``
       (:ref:`componenti_rt_esecuzione`).
   * - ``govpay.metrics.batch.tag-nodo``
     - ``true``
     - Tag ``nodo`` con il cluster-id su tutte le metriche.

.. code-block:: bash

   curl http://localhost:10001/actuator/health       # stato, compresa la connessione al database
   curl http://localhost:10001/actuator/prometheus   # metriche in formato Prometheus

Anche ``/actuator/prometheus`` risponde a chiunque raggiunga la porta: in
produzione conviene spostare gli endpoint actuator su una porta dedicata con
``management.server.port``, raggiungibile solo dalla rete di monitoraggio.

L'endpoint ``loggers``, che cambia i livelli di log a caldo, non è esposto di
default perché il servizio non ha autenticazione. Va abilitato solo insieme a
una porta dedicata non raggiungibile dall'esterno, per esempio
``management.server.port=9090`` e
``management.endpoints.web.exposure.include=health,info,metrics,prometheus,loggers``.
In alternativa i livelli si cambiano dalla console, tramite la tabella
``configurazione``.
