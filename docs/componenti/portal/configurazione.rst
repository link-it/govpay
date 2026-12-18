.. _componenti_portal_configurazione:

Configurazione
==============

Le proprietà si impostano in un file ``application.properties`` esterno
(:ref:`componenti_portal_dispiegamento`), da riga di comando
(``-D<proprietà>=<valore>``) o con le variabili d'ambiente equivalenti di Spring
Boot, per esempio ``govpay.pendenze.base-url`` → ``GOVPAY_PENDENZE_BASE_URL``.
Con l'immagine Docker si usano anche le variabili descritte in
:ref:`componenti_portal_docker`.

Configurazione in GovPay
------------------------

Parte della configurazione del servizio è in GovPay, nella console di gestione
(:ref:`govpay_console`), e il servizio la legge dal database:

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Dove
     - Cosa
   * - Applicazioni (:ref:`govpay_configurazione_applicazioni`)
     - L'applicazione con cui il servizio crea le pendenze di pagamento
       spontaneo con l'API Pendenze, autenticata con HTTP Basic e autorizzata
       sugli Enti e sui tipi pendenza del portale. Le sue credenziali vanno in
       ``govpay.pendenze.username`` e ``govpay.pendenze.password``.
   * - Tipi pendenza dell'Ente (:ref:`govpay_configurazione_enti_spontaneo`)
     - Abilitazione del pagamento spontaneo, definizione del form e
       trasformazione FreeMarker che produce la pendenza dai dati del form.
       Il portale elenca i tipi pendenza abilitati, con il pagamento
       spontaneo abilitato e un form definito.
   * - Impostazioni, Protezione API pubbliche (:ref:`utente_impostazioni`)
     - Abilitazione e parametri del reCAPTCHA per le operazioni pubbliche:
       URL di verifica, chiavi, soglia, nome del parametro con il token,
       timeout, blocco se la verifica non riesce. Il servizio non ha
       proprietà proprie per il reCAPTCHA.
   * - Impostazioni, Servizio Giornale degli Eventi (:ref:`utente_impostazioni`)
     - URL e autenticazione di govpay-gde-api, nel connettore
       ``govpay_gde_api``: se il connettore è abilitato il servizio vi invia
       gli eventi delle sue operazioni.
   * - Livelli di log
     - Riga ``log_level`` della tabella ``configurazione``, modificata dalla
       console: il servizio la rilegge entro l'intervallo di refresh, senza
       riavvio.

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
   * - ``spring.jpa.database-platform``
     - dedotto dal driver
     - Dialetto Hibernate.
   * - ``spring.jpa.mapping-resources``
     - \-
     - Mapping ORM del database: ``META-INF/orm-postgres.xml``,
       ``orm-mysql.xml``, ``orm-oracle.xml``, ``orm-sqlserver.xml``,
       ``orm-hsql.xml`` o ``orm-h2.xml``. Oggi i file sono vuoti e la
       proprietà è facoltativa; l'immagine Docker la imposta.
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
container; con il war il pool, e il suo isolamento delle transazioni, sono
quelli del datasource dell'application server.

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

Le colonne data e ora del database contengono l'ora ``Europe/Rome``, secondo
la convenzione dei componenti GovPay, che imposta anche la configurazione di
Hibernate (``hibernate.jdbc.time_zone``): non va sovrascritta. Il servizio
restituisce queste date con l'offset di ``Europe/Rome``.

Autenticazione e sessione
-------------------------

L'autenticazione è demandata a un reverse proxy, o a un Service Provider SPID,
che dopo il login inoltra i dati dell'utente in header HTTP. Una richiesta con
l'header del codice fiscale valorizzato è autenticata, con il prefisso
``TINIT-`` rimosso; le altre sono anonime. Gli header vanno accettati **solo
dal proxy**, che deve rimuovere quelli eventualmente inviati dal client.

.. list-table::
   :header-rows: 1
   :widths: 40 20 40

   * - Proprietà
     - Default
     - Descrizione
   * - ``govpay.security.spid-headers.fiscal-number``
     - ``X-SPID-FISCALNUMBER``
     - Header con il codice fiscale dell'utente: se valorizzato la richiesta
       è autenticata.
   * - ``govpay.security.spid-headers.name``
     - ``X-SPID-NAME``
     - Header con il nome.
   * - ``govpay.security.spid-headers.family-name``
     - ``X-SPID-FAMILYNAME``
     - Header con il cognome.
   * - ``govpay.security.spid-headers.email``
     - ``X-SPID-EMAIL``
     - Header con l'email.
   * - ``govpay.security.spid-headers.mobile-phone``
     - ``X-SPID-MOBILEPHONE``
     - Header con il cellulare.
   * - ``govpay.security.spid-headers.address``
     - ``X-SPID-ADDRESS``
     - Header con l'indirizzo.
   * - ``govpay.security.login-redirect-urls.<urlID>``
     - \-
     - URL a cui ``GET /login/{urlID}`` redirige dopo aver creato la sessione.
   * - ``govpay.security.logout-redirect-urls.<urlID>``
     - \-
     - URL a cui ``GET /logout/{urlID}`` redirige dopo il logout.
   * - ``server.servlet.session.cookie.name``
     - ``JSESSIONID``
     - Nome del cookie di sessione (jar e container; war dalla 2.0.2). Va
       cambiato quando sullo stesso host ci sono altre applicazioni con il
       cookie ``JSESSIONID`` e ``Path=/``, vedi sotto.
   * - ``server.servlet.session.cookie.path``
     - context path
     - Path del cookie di sessione (jar e container; war dalla 2.0.2).
   * - ``server.servlet.session.cookie.domain``
     - \-
     - Dominio del cookie di sessione (jar e container; war dalla 2.0.2).
   * - ``server.servlet.session.cookie.same-site``
     - ``lax``
     - Attributo SameSite del cookie di sessione (solo jar e
       container); con il war si imposta nel contesto di Tomcat
       (:ref:`componenti_portal_dispiegamento`).

Le URL di redirect sono una whitelist: un ``urlID`` non configurato restituisce
``404``. I parametri della richiesta originale sono inoltrati alla URL di
redirect: con

.. code-block:: properties

   govpay.security.login-redirect-urls.portale=https://portale.example.org/area-riservata

la richiesta ``GET /login/portale?lang=it`` redirige a
``https://portale.example.org/area-riservata?lang=it``.

Regole applicate dal servizio:

- **Sessione:** ``GET /login`` crea la sessione (cookie ``JSESSIONID``, nome
  configurabile), con al massimo due sessioni contemporanee per utente;
  ``GET /logout`` la invalida e rimuove il cookie.
- **CSRF:** il servizio restituisce il token nel cookie ``XSRF-TOKEN``, con
  SameSite ``Lax``; le richieste ``POST`` devono rimandarlo nell'header
  ``X-XSRF-TOKEN``.
- **Hardening degli accessi anonimi:** se la protezione delle API pubbliche è
  abilitata in GovPay, ``addPendenza`` e ``getAvviso`` richiesti senza
  autenticazione richiedono un token reCAPTCHA valido, nel parametro o
  nell'header indicato dalla configurazione (per esempio
  ``gRecaptchaResponse``). Per ``getAvviso`` basta in alternativa il parametro
  ``UUID`` della pendenza, verificato sul database. Con la protezione
  disabilitata le due operazioni sono pubbliche senza controlli.
- Le richieste che non corrispondono a nessuna regola, e quelle che non
  superano i controlli, sono rifiutate con ``403``.

API Pendenze e Stampe
---------------------

.. list-table::
   :header-rows: 1
   :widths: 35 20 45

   * - Proprietà
     - Default
     - Descrizione
   * - ``govpay.pendenze.base-url``
     - \-
     - URL base dell'API Pendenze v2 di GovPay, per esempio
       ``http://govpay.example.org:8080/govpay-api-pendenze/rs/basic/v2``.
   * - ``govpay.pendenze.username``
     - \-
     - Utente HTTP Basic dell'applicazione GovPay con cui creare le pendenze.
   * - ``govpay.pendenze.password``
     - \-
     - Password dell'applicazione.
   * - ``govpay.stampe.base-url``
     - \-
     - URL base di govpay-stampe-api: ``http://<host>:10003`` per jar o
       container, ``http://<host>:<porta>/govpay-stampe-api`` per il war.
   * - ``govpay.stampe.logo.pagopa``
     - logo pagoPA
     - Logo pagoPA stampato sulle ricevute: testo base64 dell'immagine, anche
       come data URI ``data:image/png;base64,...``.
   * - ``govpay.stampe.pay-on-website``
     - ``false``
     - L'avviso si può pagare anche dal sito dell'ente: la stampa riporta
       "oppure sul sito di <ente>, ...". Da attivare quando è in esercizio il
       portale di pagamento dell'ente collegato a queste API.

Le chiamate all'API Pendenze usano il fuso orario ``portal.time-zone``. Nel
PDF dell'avviso la data entro cui pagare segue la precedenza del core GovPay:
se la proprietà ``nascondiDataScadenzaAvviso`` della pendenza vale ``true`` non
c'è nessuna data; altrimenti si usa la proprietà ``dataScandenzaAvviso``, poi
``dataValidita``, poi ``dataScadenza``.

Pagamento spontaneo
-------------------

1. Il portale legge con ``getTipoPendenza`` la definizione del form
   configurata in GovPay per il tipo pendenza dell'Ente.
2. L'utente compila il form e il portale lo invia con ``addPendenza``.
3. Se il tipo pendenza ha una trasformazione FreeMarker, il servizio la
   applica al JSON del form e ottiene la pendenza; senza trasformazione il
   JSON del form deve essere già una pendenza.
4. Il servizio imposta Ente e tipo pendenza indicati nel path e crea la
   pendenza con l'API Pendenze di GovPay
   (``PUT /pendenze/{idA2A}/{idPendenza}``), con le credenziali del servizio.
5. Il servizio restituisce la pendenza creata, con il numero avviso e
   l'``UUID`` con cui scaricare l'avviso.

La pendenza prodotta deve contenere ``idA2A`` e ``idPendenza``; i parametri
``idA2A`` e ``idPendenza`` della richiesta, se presenti, li sostituiscono.

Variabili disponibili nel template di trasformazione:

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Variabile
     - Contenuto
   * - ``jsonPath``
     - Il JSON del form, letto con espressioni JsonPath, per esempio
       ``jsonPath.read("$.importo")``.
   * - ``requestBody``
     - Il JSON del form come testo.
   * - ``utente``
     - L'utente autenticato, se presente: ``codiceFiscale``, ``nome``,
       ``cognome``, ``email``.
   * - ``header``, ``queryParams``, ``pathParams``
     - Header, parametri e parametri del path della richiesta.
   * - ``idDominio``, ``idTipoVersamento``
     - Ente e tipo pendenza della richiesta.
   * - ``date``, ``transactionId``
     - Data corrente e un identificativo casuale.
   * - ``class``, ``new``
     - Accesso a metodi statici e costruttori delle classi Java.

I template scritti per GovPay 3.x richiamano classi Java per nome completo con
``class["..."]``. Il servizio contiene classi di compatibilità, con lo stesso
package e la stessa interfaccia, per ``org.openspcoop2.utils.json.JSONUtils`` e
``it.govpay.core.utils.rawutils.JSONUtils``; sono disponibili anche le classi
del JDK, come ``java.util.Calendar``. Se un template richiama una classe che
non c'è, per esempio ``it.govpay.core.utils.SimpleDateFormatUtils`` o
``it.govpay.core.utils.CSVUtils``, la creazione della pendenza fallisce con
``422`` e l'errore nomina la classe.

Server e API
------------

.. list-table::
   :header-rows: 1
   :widths: 40 20 40

   * - Proprietà
     - Default
     - Descrizione
   * - ``server.port``
     - ``8080``
     - Porta HTTP del servizio (solo jar e container).
   * - ``portal.time-zone``
     - ``Europe/Rome``
     - Fuso orario delle date nelle risposte e nelle chiamate all'API
       Pendenze.
   * - ``spring.mvc.date-format``
     - ``yyyy-MM-dd``
     - Formato delle date nei parametri.
   * - ``spring.mvc.datetime-format``
     - ``yyyy-MM-dd'T'HH:mm:ssZZZ``
     - Formato di data e ora nei parametri.
   * - ``spring.jackson.default-property-inclusion``
     - ``non_null``
     - Esclude i campi nulli dalle risposte JSON.
   * - ``springdoc.api-docs.path``
     - ``/api-docs``
     - Path della specifica OpenAPI generata.
   * - ``springdoc.swagger-ui.path``
     - ``/swagger-ui.html``
     - Path della Swagger UI.
   * - ``springdoc.swagger-ui.enabled``
     - ``true``
     - Abilita la Swagger UI.

Il servizio risponde alla radice del contesto: un eventuale prefisso, per
esempio ``/govpay-portal-api``, è aggiunto dal reverse proxy o dal contesto
del war.

Con il prefisso aggiunto dal reverse proxy, come nell'esecuzione con Docker,
il cookie di sessione ha ``Path=/``. Se lo stesso host pubblica anche la
console (govpay-console-api) o un'altra applicazione con il cookie
``JSESSIONID`` alla radice, il browser tratta i due cookie come uno solo: il
login in un'applicazione sovrascrive la sessione dell'altra e il portale
risponde ``403``. In quel caso si dà al portale un nome proprio:

.. code-block:: properties

   server.servlet.session.cookie.name=GOVPAY_PORTAL_SESSIONID

(variabile ``SERVER_SERVLET_SESSION_COOKIE_NAME``). Fino alla 2.0.1 il logout
rimuove sempre il cookie ``JSESSIONID``: con un nome proprio il cookie resta
nel browser, senza effetti perché la sessione è comunque invalidata. Con il
war, dalla 2.0.2, si usa questa proprietà e non l'attributo ``sessionCookieName`` del contesto di Tomcat, che
il logout non vede. Il cookie ``XSRF-TOKEN`` può restare condiviso: il
controllo CSRF confronta solo header e cookie della stessa richiesta.

Giornale degli Eventi e connettori
----------------------------------

URL e autenticazione del Giornale degli Eventi non sono proprietà del
servizio: sono nel connettore ``govpay_gde_api`` di GovPay.

.. list-table::
   :header-rows: 1
   :widths: 40 20 40

   * - Proprietà
     - Default
     - Descrizione
   * - ``govpay.portal.cluster-id``
     - ``portal-api``
     - Identificativo del nodo, registrato negli eventi (variabile
       ``CLUSTER_ID``).
   * - ``govpay.client.cache.enabled``
     - ``false``
     - Carica i connettori all'avvio e li tiene in cache, invece di leggerli
       dal database a ogni uso.
   * - ``govpay.client.async.core-pool-size``
     - ``10``
     - Thread minimi per l'invio asincrono degli eventi.
   * - ``govpay.client.async.max-pool-size``
     - ``50``
     - Thread massimi per l'invio asincrono degli eventi.
   * - ``govpay.client.async.queue-capacity``
     - ``100``
     - Eventi in coda in attesa di invio.

Logging
-------

.. list-table::
   :header-rows: 1
   :widths: 40 20 40

   * - Proprietà
     - Default
     - Descrizione
   * - ``logging.file.name``
     - \- (solo console)
     - File di log; nel container ``/var/log/govpay-portal/govpay-portal-api.log``.
   * - ``logging.level.it.govpay``
     - ``INFO``
     - Livello di log dei package GovPay.
   * - ``logging.pattern.level``
     - ``%5p [%X{transactionId:-},%X{correlationId:-}]``
     - Aggiunge a ogni riga transaction id e correlation id.
   * - ``govpay.logging.livelli-dinamici.enabled``
     - ``true``
     - Livelli di log letti dalla riga ``log_level`` della tabella
       ``configurazione``.
   * - ``govpay.logging.livelli-dinamici.intervallo-refresh``
     - ``60s``
     - Intervallo di rilettura dei livelli dal database (variabile
       ``LOG_LEVEL_REFRESH_INTERVAL``).
   * - ``govpay.logging.livelli-dinamici.logger-gestiti[0]``
     - ``it.govpay``
     - Prefissi dei logger modificabili da database.

Il correlation id è letto dall'header ``X-Correlation-ID`` o ``X-Request-ID``
della richiesta, o generato se manca, ed è restituito in risposta insieme al
transaction id; è propagato anche alle chiamate verso l'API Pendenze e
govpay-stampe-api.

Monitoraggio
------------

.. list-table::
   :header-rows: 1
   :widths: 40 20 40

   * - Proprietà
     - Default
     - Descrizione
   * - ``management.server.port``
     - ``9090``
     - Porta dedicata agli endpoint actuator, separata da quella del servizio
       (variabile ``MANAGEMENT_SERVER_PORT``).
   * - ``management.endpoints.web.exposure.include``
     - ``health,prometheus``
     - Endpoint actuator esposti; la configurazione di sicurezza autorizza
       solo questi due, ogni altro endpoint aggiunto risponde ``403``.
   * - ``management.metrics.distribution.slo.http.server.requests``
     - ``100ms,500ms,1s,2s,5s``
     - Soglie di latenza delle metriche, compresa quella SLA pagoPA di 2s.
   * - ``management.metrics.distribution.percentiles-histogram.http.server.requests``
     - ``true``
     - Istogrammi delle latenze delle richieste ricevute.
   * - ``management.metrics.distribution.percentiles-histogram.http.client.requests``
     - ``true``
     - Istogrammi delle latenze delle chiamate verso API Pendenze, Stampe e
       GDE.
   * - ``management.metrics.tags.application``
     - ``govpay-portal-api``
     - Tag che identifica il servizio nelle metriche.
   * - ``govpay.metrics.enabled``
     - ``false``
     - Metriche aggiuntive: durata delle richieste divisa tra tempo interno e
       chiamate esterne, durata delle chiamate per servizio.

.. code-block:: bash

   curl http://localhost:9090/actuator/health       # stato, usato dalle probe dei container
   curl http://localhost:9090/actuator/prometheus   # metriche in formato Prometheus

Sulla porta del servizio gli stessi path rispondono ``404``. Gli endpoint non
hanno autenticazione: la porta di management va tenuta su una rete interna.
L'endpoint ``loggers`` non è esposto: i livelli di log si cambiano dalla
console.
