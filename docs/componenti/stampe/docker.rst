.. _componenti_stampe_docker:

Esecuzione con Docker
=====================

L'immagine è pubblicata su Docker Hub come
`linkitaly/govpay-stampe-api <https://hub.docker.com/r/linkitaly/govpay-stampe-api>`_
per le release e come ``linkitaly/govpay-stampe-api-dev`` per le versioni di
sviluppo, a ogni push sui rami di linea. Per GovPay 3.11, finché la linea 2.1
non ha una release, l'immagine è
``linkitaly/govpay-stampe-api-dev:2.1.0-SNAPSHOT``, aggiornata a ogni push sul
ramo ``3.11.x``; negli esempi seguenti va usata al posto di
``linkitaly/govpay-stampe-api:<versione>``.

- **Porta:** ``10003``.
- **Database e driver JDBC:** non servono.
- **Log:** sullo standard output e in ``/var/log/govpay-stampe/govpay-stampe-api.log``.
- **Utente:** il processo gira come utente non privilegiato ``govpay``.
- **Costruzione dell'immagine in locale:** `docker/DOCKER.md <https://github.com/link-it/govpay-stampe-api/blob/3.11.x/docker/DOCKER.md>`__.

Avvio con docker run
--------------------

.. code-block:: bash

   docker run -d --name govpay-stampe -p 10003:10003 \
     linkitaly/govpay-stampe-api:<versione>

All'avvio il container scrive nel log un riepilogo della configurazione (porta,
fuso orario, memoria della JVM); il servizio è pronto quando l'health check
risponde ``UP``:

.. code-block:: bash

   docker logs govpay-stampe
   curl http://localhost:10003/actuator/health

Avvio con Docker Compose
------------------------

Frammento di servizio, con l'health check che permette ai componenti che
producono PDF di partire solo quando il servizio risponde:

.. code-block:: yaml

   services:
     govpay-stampe:
       image: linkitaly/govpay-stampe-api:${STAMPE_VERSION}
       environment:
         LOGGING_LEVEL_IT_GOVPAY: INFO
       volumes:
         - ./logs:/var/log/govpay-stampe
       healthcheck:
         test: ["CMD", "wget", "--quiet", "--tries=1", "--spider", "http://localhost:10003/actuator/health"]
         interval: 30s
         timeout: 10s
         retries: 3
         start_period: 1m
       restart: unless-stopped

Nei servizi che lo chiamano, con la URL base ``http://govpay-stampe:10003``:

.. code-block:: yaml

       depends_on:
         govpay-stampe: {condition: service_healthy}

L'ambiente completo, con il core, il database e tutti i componenti, è
descritto in :ref:`inst_container`.

Variabili d'ambiente
--------------------

Oltre alle variabili seguenti si possono usare tutte le proprietà di
:ref:`componenti_stampe_configurazione` in forma di variabile Spring Boot, per
esempio ``LOGGING_LEVEL_IT_GOVPAY=DEBUG``. Nessuna variabile è obbligatoria.

.. list-table::
   :header-rows: 1
   :widths: 40 18 42

   * - Variabile
     - Default
     - Descrizione
   * - ``SERVER_PORT``
     - ``10003``
     - Porta HTTP del servizio.
   * - ``STAMPE_TIME_ZONE``
     - ``Europe/Rome``
     - Fuso orario delle date nel JSON (``stampe.time-zone``).
   * - ``TZ``
     - ``Europe/Rome``
     - Fuso orario del sistema operativo del container.
   * - ``MANAGEMENT_SERVER_PORT``
     - porta del servizio
     - Porta dedicata agli endpoint actuator.
   * - ``MANAGEMENT_ENDPOINTS``
     - ``health,prometheus``
     - Endpoint actuator esposti.
   * - ``GOVPAY_STAMPE_JVM_MAX_RAM_PERCENTAGE``
     - ``80``
     - ``-XX:MaxRAMPercentage`` della JVM.
   * - ``GOVPAY_STAMPE_JVM_INITIAL_RAM_PERCENTAGE``
     - \-
     - ``-XX:InitialRAMPercentage`` della JVM.
   * - ``GOVPAY_STAMPE_JVM_MIN_RAM_PERCENTAGE``
     - \-
     - ``-XX:MinRAMPercentage`` della JVM.
   * - ``GOVPAY_STAMPE_JVM_MAX_METASPACE_SIZE``
     - \-
     - ``-XX:MaxMetaspaceSize`` della JVM.
   * - ``GOVPAY_STAMPE_JVM_MAX_DIRECT_MEMORY_SIZE``
     - \-
     - ``-XX:MaxDirectMemorySize`` della JVM.
   * - ``JAVA_OPTS``
     - \-
     - Opzioni aggiuntive della JVM.

Esempio con limite di memoria del container e actuator su una porta dedicata:

.. code-block:: bash

   docker run -d --name govpay-stampe -p 10003:10003 \
     --memory=1g \
     -e GOVPAY_STAMPE_JVM_MAX_RAM_PERCENTAGE=75 \
     -e MANAGEMENT_SERVER_PORT=9090 \
     linkitaly/govpay-stampe-api:<versione>

.. warning::

   Il servizio non applica autenticazione: pubblicare la porta ``10003``
   solo sulla rete interna dei componenti GovPay. In Docker Compose è
   sufficiente non dichiarare ``ports`` e lasciare il servizio sulla rete
   interna del progetto.
