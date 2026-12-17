.. _componenti_stampe_configurazione:

Configurazione
==============

Le proprietà si impostano in un file ``application.properties`` esterno
(:ref:`componenti_stampe_dispiegamento`), da riga di comando
(``-D<proprietà>=<valore>``) o con le variabili d'ambiente equivalenti di Spring
Boot, per esempio ``stampe.time-zone`` → ``STAMPE_TIMEZONE`` o
``STAMPE_TIME_ZONE``. Con l'immagine Docker si usano le variabili descritte in
:ref:`componenti_stampe_docker`.

Il servizio funziona senza alcuna configurazione: tutte le proprietà hanno un
valore di default.

Configurazione nei componenti che lo usano
------------------------------------------

I componenti che producono PDF ricevono la URL base del servizio nella propria
configurazione, per esempio ``govpay.stampe.base-url`` in govpay-portal-api (:ref:`componenti_portal`). La
URL è la base del servizio, senza ``/standard`` o ``/receipt``:

- jar o container: ``http://<host>:10003`` (o la porta impostata con
  ``server.port``);
- war su application server: ``http://<host>:<porta>/govpay-stampe-api``.

Server e API
------------

.. list-table::
   :header-rows: 1
   :widths: 35 20 45

   * - Proprietà
     - Default
     - Descrizione
   * - ``server.port``
     - ``8080`` (``10003`` nel container)
     - Porta HTTP del servizio (solo jar e container).
   * - ``spring.mvc.servlet.path``
     - ``/``
     - Base path delle API.
   * - ``stampe.time-zone``
     - ``Europe/Rome``
     - Fuso orario usato per le date nel JSON.
   * - ``stampe.debugInputJasper``
     - ``false``
     - Scrive nel log, a livello ``DEBUG``, l'XML passato ai layout dei
       documenti. Contiene i dati personali del debitore: da usare solo in
       diagnosi.
   * - ``spring.mvc.date-format``
     - ``yyyy-MM-dd``
     - Formato delle date nei parametri.
   * - ``spring.mvc.datetime-format``
     - ``yyyy-MM-dd'T'HH:mm:ssZZZ``
     - Formato di data e ora nei parametri.
   * - ``spring.mvc.throw-exception-if-no-handler-found``
     - ``true``
     - Risponde con un errore applicativo (``404`` in
       ``application/problem+json``) sui path inesistenti.
   * - ``springdoc.api-docs.enabled``
     - ``true``
     - Pubblica la specifica OpenAPI su ``/v3/api-docs`` e la Swagger UI su
       ``/swagger-ui/index.html``.

Le etichette stampate negli avvisi, per lingua, sono nel file ``avvisi.properties``
incluso nel jar e non si configurano dall'esterno.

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
     - File di log; nel container ``/var/log/govpay-stampe/govpay-stampe-api.log``.
   * - ``logging.level.it.govpay``
     - ``INFO``
     - Livello di log dei package GovPay.
   * - ``logging.pattern.level``
     - ``%5p [%X{transactionId:-},%X{correlationId:-}]``
     - Aggiunge a ogni riga transaction id e correlation id.
   * - ``govpay.logging.tracciatura.enabled``
     - ``true``
     - Genera il transaction id e legge il correlation id dalle richieste.
   * - ``govpay.logging.livelli-dinamici.enabled``
     - ``false``
     - Livelli di log letti da database: non attivi, il servizio non usa il
       database di GovPay.

Il correlation id è letto dall'header ``X-Correlation-ID`` o ``X-Request-ID``
della richiesta, o generato se manca, ed è restituito in risposta insieme al
transaction id (``X-Transaction-ID``): la generazione di un PDF è così
correlabile ai log del componente che l'ha chiesta.

Un logo che non si può stampare (formato non riconosciuto, immagine danneggiata,
SVG con risorse esterne) non blocca il documento, che viene prodotto senza quel
logo: il log riporta un ``WARN`` con il campo, il codice fiscale dell'ente e la
causa.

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
     - ``health,prometheus``
     - Endpoint actuator esposti (variabile ``MANAGEMENT_ENDPOINTS``).
   * - ``management.endpoint.health.probes.enabled``
     - ``true``
     - Gruppi ``liveness`` e ``readiness`` dell'health check.
   * - ``management.metrics.distribution.percentiles-histogram.http.server.requests``
     - ``true``
     - Istogrammi delle latenze, per aggregare i percentili tra più istanze.
   * - ``management.metrics.distribution.slo.http.server.requests``
     - ``100ms,500ms,1s,2s,5s``
     - Soglie di latenza delle metriche, compresa quella SLA pagoPA di 2s.
   * - ``management.metrics.tags.application``
     - ``govpay-stampe-api``
     - Tag che identifica il servizio nelle metriche.

.. code-block:: bash

   curl http://localhost:10003/actuator/health             # stato complessivo
   curl http://localhost:10003/actuator/health/liveness    # probe di liveness
   curl http://localhost:10003/actuator/health/readiness   # probe di readiness
   curl http://localhost:10003/actuator/prometheus         # metriche in formato Prometheus

L'endpoint ``loggers``, che cambia i livelli di log a caldo, non è esposto di
default perché il servizio non ha autenticazione. Va abilitato solo insieme a
una porta dedicata non raggiungibile dall'esterno, per esempio
``management.server.port=9090`` e
``management.endpoints.web.exposure.include=health,prometheus,loggers``.
