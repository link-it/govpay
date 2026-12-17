.. _componenti_aca_configurazione:

Configurazione
==============

Le proprietà si impostano in un file ``application.properties`` esterno
(:ref:`componenti_aca_dispiegamento`), da riga di comando
(``-D<proprietà>=<valore>`` o ``--<proprietà>=<valore>``) o con le variabili
d'ambiente equivalenti di Spring Boot, per esempio
``it.govpay.gpd.batch.clusterId`` → ``IT_GOVPAY_GPD_BATCH_CLUSTERID``. Fanno
eccezione le proprietà ``spring.datasource.hikari.connection-*``
(`Database`_). Con l'immagine Docker si usano anche le variabili descritte in
:ref:`componenti_aca_docker`.

Configurazione in GovPay
------------------------

URL, autenticazione e versione delle API del GPD e del GDE non sono proprietà
del batch: il batch le legge dai connettori di GovPay (tabella ``connettori``).

- **GPD:** connettore della sezione *Servizio ACA* dell'intermediario
  (:ref:`govpay_configurazione_intermediari`), indicato dal campo
  ``cod_connettore_aca`` della tabella ``intermediari``. Per ogni pendenza il
  batch usa il connettore dell'intermediario del dominio.
- **Giornale degli Eventi:** connettore ``govpay_gde_api``, configurato nelle
  Impostazioni della console (:ref:`utente_impostazioni`). Se non è abilitato
  il batch non invia eventi.

Per avviare il batch dalla console, GovPay usa la proprietà
``it.govpay.batch.aca.endpoint.url`` di ``govpay.properties``, con la URL
dell'API REST del batch (:ref:`inst_componenti_aggiuntivi`):

- jar o container: ``http://<host>:10001/api/batch``;
- war su application server: ``http://<host>:<porta>/govpay-aca-batch/api/batch``.

Elaborazione e schedulazione
----------------------------

.. list-table::
   :header-rows: 1
   :widths: 35 20 45

   * - Proprietà
     - Default
     - Descrizione
   * - ``it.govpay.gpd.batch.dbreader.sogliaTemporaleRicercaPendenze.numeroGiorni``
     - ``7``
     - Giorni, dalla data di ultima modifica, entro cui una pendenza viene
       considerata.
   * - ``it.govpay.gpd.batch.jobs.gpdSenderJob.steps.spedizionePendenzaStep.chunk-size``
     - ``10``
     - Pendenze elaborate per transazione e fetch size della lettura.
   * - ``it.govpay.gpd.batch.policy.scarta.403.enabled``
     - ``false``
     - Con ``true`` una pendenza rifiutata dal GPD con ``403`` (Ente non
       abilitato) viene segnata come comunicata e non ritentata; con
       ``false`` resta da inviare ed è ripresa all'esecuzione successiva.
   * - ``it.govpay.gpd.standIn.enabled``
     - ``true``
     - Valore del campo ``payStandIn`` delle posizioni inviate al GPD
       (posizione pagabile in modalità stand-in).
   * - ``it.govpay.gpd.time-zone``
     - ``Europe/Rome``
     - Fuso orario con cui si registra ``data_ultima_comunicazione_aca``.
   * - ``scheduler.gpdSenderJob.fixedDelayString``
     - ``600000`` (nel container 5 minuti)
     - Intervallo tra la fine di un'esecuzione e l'avvio della successiva, in
       ms. Nel container si imposta in minuti con
       ``GOVPAY_ACA_BATCH_INTERVALLO_CRON``.
   * - ``scheduler.initialDelayString``
     - ``1``
     - Ritardo della prima esecuzione dopo l'avvio, in ms.

La proprietà ``it.govpay.gpd.batch.policy.reinvio.403.enabled`` è deprecata:
è ancora letta, con lo stesso significato, se
``it.govpay.gpd.batch.policy.scarta.403.enabled`` non è impostata, e all'avvio
il log ne segnala l'uso.

Esecuzione e cluster
--------------------

.. list-table::
   :header-rows: 1
   :widths: 35 20 45

   * - Proprietà
     - Default
     - Descrizione
   * - ``it.govpay.gpd.batch.clusterId``
     - nome dell'host (nel container l'indirizzo IP)
     - Identificativo del nodo, registrato nelle esecuzioni, negli eventi del
       GDE e nel tag ``nodo`` delle metriche: deve essere diverso su ogni nodo
       (:ref:`componenti_aca_dispiegamento`, sezione *Più nodi*).
   * - ``govpay.batch.enabled``
     - ``true``
     - Con ``false`` lo scheduler interno non avvia il job; l'avvio via REST e
       il profilo ``cron`` restano disponibili.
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
     - Avvio automatico dei job da parte di Spring Boot: resta ``false``, il
       job è avviato dallo scheduler, dall'API REST o dal profilo ``cron``.
   * - ``spring.profiles.active``
     - \- (profilo ``default``)
     - ``cron`` per eseguire il job una volta e terminare.
   * - ``spring.main.web-application-type``
     - ``servlet``
     - ``none`` per non avviare il server HTTP, da usare con il profilo
       ``cron``; nel container lo imposta l'entrypoint in esecuzione singola.
   * - ``server.port``
     - ``8080`` (``10001`` nel container)
     - Porta HTTP dell'API REST e degli endpoint actuator.
   * - ``spring.main.banner-mode``
     - ``off``
     - Banner di Spring Boot all'avvio.
   * - ``spring.jackson.default-property-inclusion``
     - ``non_null``
     - Esclude i campi nulli dal JSON.
   * - ``spring.jackson.time-zone``
     - ``Europe/Rome``
     - Fuso orario di default della JVM e dell'applicazione.
   * - ``spring.mvc.date-format``
     - ``yyyy-MM-dd``
     - Formato delle date nei parametri delle richieste REST.
   * - ``spring.mvc.datetime-format``
     - ``yyyy-MM-dd'T'HH:mm:ssZZZ``
     - Formato di data e ora nei parametri delle richieste REST.

Lo scheduler interno è attivo solo nel profilo ``default``, cioè senza profili
Spring attivi: attivando un altro profilo, diverso da ``cron``, il job parte
solo dall'API REST.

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
   * - ``spring.datasource.jndi-name``
     - \-
     - Nome JNDI del datasource, per il war su application server.
   * - ``spring.datasource.username``
     - \-
     - Utente del database.
   * - ``spring.datasource.password``
     - \-
     - Password del database.
   * - ``spring.datasource.driver-class-name``
     - dedotto dall'URL
     - Classe del driver JDBC.
   * - ``spring.jpa.database-platform``,
       ``spring.jpa.properties.hibernate.dialect``
     - dedotto dal driver
     - Dialetto Hibernate.
   * - ``spring.jpa.properties.hibernate.jdbc.time_zone``
     - ``Europe/Rome``
     - Impostata dalla libreria ``govpay-common``: le colonne temporali
       contengono l'ora ``Europe/Rome``, come nel core.
   * - ``spring.jpa.hibernate.ddl-auto``
     - ``none``
     - Gestione dello schema: lasciare ``none`` o ``validate``, lo schema è di
       GovPay.
   * - ``spring.jpa.open-in-view``
     - ``false``
     - Sessione JPA limitata al servizio, non estesa alla vista.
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
     - File di log; nel container ``/var/log/govpay-aca/govpay-aca.log``.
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

Ogni esecuzione del job ha un transaction id nuovo. Il correlation id è quello
della richiesta di avvio manuale, oppure è generato per gli avvii schedulati,
ed è registrato tra i parametri dell'esecuzione nei metadati Spring Batch.

Le modifiche ai livelli di log fatte dalla console, che li salva nella tabella
``configurazione``, raggiungono il batch entro l'intervallo di refresh, senza
riavvio.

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
   * - ``management.metrics.tags.application``
     - ``govpay-aca-batch``
     - Tag che identifica il servizio nelle metriche.
   * - ``govpay.metrics.batch.enabled``
     - ``true``
     - Metriche di esecuzione del job ``govpay_batch_*``
       (:ref:`componenti_aca_esecuzione`).
   * - ``govpay.metrics.batch.nodo``
     - ``${it.govpay.gpd.batch.clusterId:}``
     - Valore del tag ``nodo``: per default il cluster-id del nodo, da non
       cambiare.

L'endpoint ``loggers``, che cambia i livelli di log a caldo, non è esposto di
default perché il servizio non ha autenticazione. Va abilitato solo insieme a
una porta dedicata non raggiungibile dall'esterno, per esempio
``management.server.port=9090`` e
``management.endpoints.web.exposure.include=health,info,metrics,prometheus,loggers``.
In alternativa i livelli si cambiano dalla console.
