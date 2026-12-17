.. _componenti_notify_esecuzione:

Esecuzione ed elaborazione
==========================

Gli esempi usano un batch in ascolto su ``http://localhost:10001`` (container;
con il jar la porta è quella di ``server.port``); con il war la base è
``http://<host>:<porta>/govpay-notify-batch``. I dati negli esempi sono fittizi.

Modalità di esecuzione
----------------------

.. list-table::
   :header-rows: 1
   :widths: 20 30 50

   * - Modalità
     - Come si attiva
     - Comportamento
   * - Scheduler interno
     - default (nessun profilo)
     - Il processo resta attivo, esegue ``rtNotifyJob`` e, se abilitato,
       ``rtSendJob``, ed espone l'API REST e gli endpoint actuator.
   * - Esecuzione singola
     - ``--spring.profiles.active=cron`` (nel container
       ``GOVPAY_NOTIFY_BATCH_USA_CRON=true``)
     - Esegue ``rtNotifyJob`` una volta e termina: la pianificazione è
       affidata a un cron esterno. ``rtSendJob`` non viene eseguito.

Con lo scheduler interno i due job hanno schedulazioni indipendenti:

.. list-table::
   :header-rows: 1
   :widths: 18 82

   * - Job
     - Schedulazione
   * - ``rtNotifyJob``
     - Prima esecuzione subito dopo l'avvio (``scheduler.initialDelayString``,
       1 ms), le successive dopo ``scheduler.rtNotifyJob.fixedDelayString`` ms
       dalla fine della precedente: 2 ore di default, nel container
       ``GOVPAY_NOTIFY_BATCH_INTERVALLO_CRON`` minuti.
   * - ``rtSendJob``
     - Solo con ``govpay.batch.rt-send.enabled=true``, secondo l'espressione
       cron ``scheduler.rtSendJob.cron``: di default ogni minuto, al secondo 0.
       Se l'esecuzione precedente è ancora in corso, su questo o su un altro
       nodo, il turno viene saltato.

Con ``govpay.batch.enabled=false`` lo scheduler non avvia nessuno dei due job,
che restano avviabili via REST.

Nell'esecuzione singola l'exit code del processo indica l'esito:

.. list-table::
   :header-rows: 1
   :widths: 15 85

   * - Exit code
     - Significato
   * - ``0``
     - Job completato (``COMPLETED``), oppure non avviato perché già in
       esecuzione su questo o su un altro nodo.
   * - ``1``
     - Job terminato con uno stato diverso da ``COMPLETED`` (per esempio
       ``FAILED``), job non avviabile, oppure esecuzione bloccata che non è
       stato possibile superare.

Un exit code ``0`` non distingue quindi un job completato da uno saltato:
l'esito va letto nei log o nelle tabelle Spring Batch. Esempio di pianificazione
ogni due ore in ``/etc/cron.d/govpay-notify``, con la disposizione dei file del
servizio systemd (:ref:`componenti_notify_dispiegamento`):

.. code-block:: text

   0 */2 * * * govpay /usr/bin/java -Dloader.path=/opt/govpay-notify/jdbc-drivers -jar /opt/govpay-notify/govpay-notify-batch.jar --spring.config.additional-location=optional:file:/etc/govpay-notify/ --spring.profiles.active=cron

Avvio manuale via REST
----------------------

Con lo scheduler interno il batch espone sotto ``/api/batch`` l'API comune ai
batch GovPay, la stessa usata da GovPay per avviare il batch e leggerne lo
stato. La specifica è nell'`openapi.yaml di govpay-common
<https://github.com/link-it/govpay-common/blob/3.11.x/src/main/resources/batch/openapi.yaml>`__.

Dalla 3.11 GovPay chiama ``/run`` di questo batch, all'URL della proprietà
``it.govpay.batch.notifica.endpoint.url``, anche quando si esegue l'operazione
``spedizioneNotifiche`` dell'API Backoffice; se la proprietà è vuota
l'operazione termina con errore.

L'API riguarda ``rtNotifyJob``: stato, esecuzioni e arresto si riferiscono solo
a questo job. ``rtSendJob`` si avvia insieme a lui con ``/run``, se abilitato,
ma le sue esecuzioni non compaiono nell'API: si leggono nelle tabelle Spring
Batch e nelle metriche.

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - Metodo e path
     - Descrizione
   * - ``GET /api/batch/run``
     - Avvia ``rtNotifyJob`` in modo asincrono: ``202``, oppure ``409`` se è
       già in esecuzione. Se ``govpay.batch.rt-send.enabled=true`` avvia anche
       ``rtSendJob``, senza influire sulla risposta.
   * - ``GET /api/batch/run?force=true``
     - Avvia ``rtNotifyJob`` anche se risulta un'esecuzione in corso, che
       viene abbandonata. ``rtSendJob``, se abilitato, parte solo se non è già
       in esecuzione.
   * - ``GET /api/batch/status``
     - Stato corrente di ``rtNotifyJob``.
   * - ``GET /api/batch/lastExecution``
     - Ultima esecuzione conclusa.
   * - ``GET /api/batch/nextExecution``
     - Prossima esecuzione stimata.
   * - ``GET /api/batch/info``
     - Nome e descrizione del batch.
   * - ``GET /api/batch/executions``
     - Elenco paginato delle esecuzioni, dalla più recente.
   * - ``GET /api/batch/executions/{executionId}``
     - Dettaglio di un'esecuzione.
   * - ``DELETE /api/batch/executions/{executionId}``
     - Richiede l'arresto di un'esecuzione in corso.
   * - ``GET /api/batch/cache/clear``
     - Svuota la cache dei connettori e dei client verso l'Ente.

.. warning::

   L'API non ha autenticazione: chiunque raggiunga la porta può avviare o
   fermare il batch. Va esposta solo sulla rete interna.

Avvio
~~~~~

.. code-block:: bash

   curl -i http://localhost:10001/api/batch/run

Il job parte in background e il servizio risponde subito, senza corpo:

.. code-block:: http

   HTTP/1.1 202

Se il job è già in esecuzione la risposta è un errore in formato Problem
Details (RFC 7807):

.. code-block:: json

   {
     "title": "Conflitto",
     "status": 409,
     "detail": "Il job rtNotifyJob è già in esecuzione (JobExecution ID: 42, Cluster: 172.18.0.8). Usa il parametro force=true per terminarlo forzatamente."
   }

``force=true`` abbandona l'esecuzione in corso e ne avvia una nuova: va usato
solo quando l'esecuzione risulta bloccata. Un'esecuzione senza aggiornamenti da
più di ``govpay.batch.stale-threshold-minutes`` minuti è comunque considerata
bloccata e superata anche senza ``force``.

Stato e ultime esecuzioni
~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   curl http://localhost:10001/api/batch/status

Con il job fermo:

.. code-block:: json

   { "running": false }

Con il job in esecuzione, con il nodo e lo step corrente:

.. code-block:: json

   {
     "running": true,
     "executionId": 42,
     "clusterId": "172.18.0.8",
     "startTime": "2026-12-16T10:00:00.412",
     "runningSeconds": 8,
     "status": "STARTED",
     "currentStep": "rtNotifyStep"
   }

L'ultima esecuzione conclusa, con esito, durata e provenienza (``SCHEDULED`` o
``MANUAL``):

.. code-block:: bash

   curl http://localhost:10001/api/batch/lastExecution

.. code-block:: json

   {
     "executionId": 41,
     "clusterId": "172.18.0.8",
     "startTime": "2026-12-16T08:00:00.105",
     "endTime": "2026-12-16T08:00:04.630",
     "durationSeconds": 4,
     "status": "COMPLETED",
     "exitCode": "COMPLETED",
     "triggerType": "SCHEDULED"
   }

La prossima esecuzione stimata di ``rtNotifyJob`` con lo scheduler interno:

.. code-block:: bash

   curl http://localhost:10001/api/batch/nextExecution

.. code-block:: json

   {
     "schedulingMode": "scheduler",
     "nextExecutionTime": "2026-12-16T10:00:04.630",
     "intervalMillis": 7200000,
     "intervalFormatted": "2 ore",
     "lastCompletedTime": "2026-12-16T08:00:04.630"
   }

Lo storico delle esecuzioni accetta i parametri ``stato`` (uno o più stati
Spring Batch separati da virgola, per esempio ``FAILED,UNKNOWN``),
``dataInizioMin`` e ``dataInizioMax`` (data e ora con fuso orario), ``page``
(da 1), ``limit`` (default 10) e ``total=true`` per avere anche il totale:

.. code-block:: bash

   curl 'http://localhost:10001/api/batch/executions?stato=FAILED&limit=5&total=true'

.. code-block:: json

   {
     "results": [
       {
         "executionId": 38,
         "status": "FAILED",
         "startTime": "2026-12-15T22:00:00.230",
         "endTime": "2026-12-15T22:00:01.914",
         "triggerType": "SCHEDULED"
       }
     ],
     "page": 1,
     "limit": 5,
     "hasNextPage": false,
     "totalResults": 1,
     "totalPages": 1
   }

Il dettaglio di un'esecuzione (``GET /api/batch/executions/38``) ha gli stessi
campi di ``lastExecution``; in ``exitDescription`` c'è il motivo del
fallimento, troncato a 500 caratteri.

Arresto e cache
~~~~~~~~~~~~~~~

.. code-block:: bash

   # richiede l'arresto di un'esecuzione in corso: 202, 404 se non esiste, 409 se non è in corso
   curl -i -X DELETE http://localhost:10001/api/batch/executions/42

   # svuota la cache dei connettori, dopo una modifica del connettore di integrazione in GovPay
   curl http://localhost:10001/api/batch/cache/clear

L'arresto è cooperativo: l'esecuzione termina al primo punto utile. La pulizia
della cache vale per entrambi i job e risponde con il testo
``Cache connettori svuotata``.

Elaborazione
------------

Entrambi i job risalgono dalla pendenza all'applicazione proprietaria e al suo
connettore di integrazione, verificano che la versione API sia ``REST_2`` e
chiamano l'API dell'Ente. Ogni chiamata all'Ente, riuscita o fallita, è
registrata nel Giornale degli Eventi, se il suo connettore è abilitato; gli
errori che bloccano l'invio prima della chiamata (configurazione e, per le
ricevute, pendenza non trovata o non migrata al modello v3) non producono
eventi e sono segnalati solo nel log. Il log di ``rtNotifyJob`` riporta
all'inizio e alla fine di ogni esecuzione un riepilogo con lo stato finale e la
durata.

Notifica delle rendicontazioni (rtNotifyJob)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Lo step ``rtNotifyStep`` elabora una rendicontazione per transazione
(``govpay.batch.notify-chunk-size``):

1. all'inizio dello step seleziona le rendicontazioni di flussi acquisiti negli
   ultimi ``govpay.batch.finestra-temporale`` giorni, collegate a un singolo
   versamento, senza pagamento, con ``esegui_recupero_rt`` falso (il recupero
   della ricevuta da parte di govpay-rt-batch non è più previsto) e
   ``notifica_inviata`` falso;
2. per ognuna risale all'applicazione della pendenza e al suo connettore,
   verifica la versione ``REST_2`` e invia la rendicontazione con
   ``POST /rendicontazioni``;
3. imposta ``notifica_inviata`` a vero secondo l'esito della chiamata.

.. list-table::
   :header-rows: 1
   :widths: 55 45

   * - Risultato
     - Effetto sulla rendicontazione
   * - Risposta ``2xx`` dell'Ente
     - Notificata (``notifica_inviata`` vero).
   * - Risposta ``400``, ``401`` o ``403`` dell'Ente
     - Notificata: non viene ritentata.
   * - Altro errore HTTP (per esempio ``404`` o ``5xx``) o di rete
     - Resta da notificare ed è ripresa all'esecuzione successiva.
   * - Configurazione non idonea: applicazione o connettore mancante o
       disabilitato, versione diversa da ``REST_2``, indice o esito della
       rendicontazione mancanti o non riconosciuti
     - Resta da notificare ed è ripresa all'esecuzione successiva; nessun
       evento nel GDE.

Le rendicontazioni rimaste da notificare sono ritentate a ogni esecuzione
finché il loro flusso esce dalla finestra temporale. Un errore su una
rendicontazione non ferma il job, che prosegue con le altre.

Il campo ``esito`` della rendicontazione inviata riporta il codice pagoPA della
rendicontazione: ``0`` → ``ESEGUITO``, ``3`` → ``REVOCATO``, ``4`` →
``ESEGUITO_STANDIN``, ``8`` → ``ESEGUITO_STANDIN_SENZA_RPT``, ``9`` →
``ESEGUITO_SENZA_RPT``. Ogni chiamata produce nel GDE un evento con tipo
``/rendicontazioni`` (categoria ``INTERFACCIA``, ruolo ``CLIENT``, componente
``API_ENTE``) con dominio, IUV, IUR, richiesta, risposta ed esito.

Spedizione delle ricevute (rtSendJob)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Lo step ``rtSendStep``, attivo solo con ``govpay.batch.rt-send.enabled=true``,
replica il thread di spedizione delle notifiche del core GovPay:

1. legge dalla tabella ``notifiche`` le righe di tipo ``RICEVUTA`` in stato
   ``DA_SPEDIRE`` con ``data_prossima_spedizione`` passata, in ordine di id,
   al massimo ``govpay.batch.rt-send.chunk-size`` (default 50) per
   esecuzione;
2. per ognuna carica con ``govpay-common-pendenze`` la pendenza della ``rpt``
   collegata, con voci, opzione di pagamento, posizione debitoria e soggetti
   debitori, e le riscossioni (``pagamenti``) della ``rpt``;
3. costruisce la ricevuta con i dati della ``rpt`` (dominio, IUV,
   identificativo della ricevuta, importo, esito, date, istituto attestante e
   XML della RT), la sezione ``pendenza`` e il modello di pagamento
   ``PAGAMENTO_AD_INIZIATIVA_PSP``, e la invia con
   ``PUT /ricevute/{idDominio}/{iuv}/{idRicevuta}``, con i parametri
   ``idSession``, ``idSessionePortale`` e ``idCarrello`` se presenti;
4. aggiorna lo stato di ogni notifica in una transazione propria.

La sezione ``pendenza`` segue le regole del modello v3:

- soggetto pagatore: il debitore dell'opzione di pagamento pagata;
- documento: identificativo e descrizione della posizione debitoria, tranne
  per le posizioni ``MIGR-<id>`` create dalla migrazione al modello v3, per
  cui il documento non è inviato; rata (piano rateale) o soglia (``ENTRO``,
  ``OLTRE``, ``RIDOTTO``, ``SCONTATO``, con i giorni quando l'opzione li ha)
  dall'opzione di pagamento;
- causale: quella della pendenza così com'è salvata; se manca, è vuota o di
  soli spazi, la descrizione della posizione debitoria;
- voci: ognuna con la riscossione corrispondente, se pagata.

I campi senza equivalente nel modello v3 (anno di riferimento, cartella,
tassonomia, direzione, divisione, dati allegati, proprietà; contabilità e
metadata delle voci) non sono valorizzati.

.. warning::
   Il core spedisce le stesse notifiche con il task abilitato da
   ``it.govpay.batch.spedizioneNotifiche.enabled`` in ``govpay.properties``,
   attivo nella configurazione predefinita anche in GovPay 3.11. Se si
   abilita ``rtSendJob`` senza disattivare quel task, le ricevute possono
   essere spedite due volte. Il task del core spedisce anche le notifiche
   diverse dalle ricevute: prima di disattivarlo va verificato che le
   applicazioni non ne abbiano bisogno. L'operazione ``spedizioneNotifiche``
   dell'API Backoffice non esegue più la spedizione del core ma avvia questo
   batch: con ``rtSendJob`` disabilitato esegue solo ``rtNotifyJob``.

.. list-table::
   :header-rows: 1
   :widths: 45 55

   * - Risultato
     - Effetto sulla notifica
   * - Risposta ``2xx`` dell'Ente
     - ``stato = SPEDITO``
   * - Errore HTTP o di rete, timeout
     - Resta ``DA_SPEDIRE``: ``tentativi_spedizione`` aumenta di uno,
       ``descrizione_stato`` riporta l'errore e ``data_prossima_spedizione``
       è spostata di ``tentativi² × 60`` secondi, al massimo 24 ore.
   * - Pendenza non migrata al modello v3 (senza opzione di pagamento)
     - Resta ``DA_SPEDIRE``, con gli stessi tentativi di un errore HTTP; la
       ricevuta parte al primo tentativo dopo la bonifica della pendenza.
   * - Applicazione senza connettore di integrazione, connettore senza
       versione o con versione diversa da ``REST_2``
     - ``stato = ANNULLATA``, con il motivo in ``descrizione_stato``: la
       notifica non viene più ripresa.
   * - Pendenza della ``rpt`` non trovata
     - ``stato = ANNULLATA``, con il motivo in ``descrizione_stato``.

Con un errore, quindi, i tentativi successivi avvengono dopo 1, 4, 9, 16
minuti e così via, fino a uno al giorno. Se il connettore indicato
dall'applicazione non esiste nella tabella ``connettori`` o è disabilitato,
l'esecuzione fallisce: le notifiche di quell'esecuzione non vengono
aggiornate, anche quelle già consegnate, e sono rispedite all'esecuzione
successiva.

Ogni chiamata all'Ente produce nel GDE un evento ``notificaRicevuta``
(componente ``API_ENTE``, come nel core GovPay) con dominio, IUV, CCP,
applicazione, identificativo della pendenza, richiesta e risposta.

Più nodi
--------

Su più nodi collegati allo stesso database ``rtNotifyJob`` e ``rtSendJob``
girano ciascuno su un solo nodo alla volta:

- lo scheduler interno di ogni nodo, prima di avviare un job, controlla i
  metadati Spring Batch: se il job è in esecuzione su un altro nodo salta il
  turno (esito ``RUNNING_ON_OTHER_NODE`` nella metrica
  ``govpay_batch_schedule_ticks_total``);
- l'avvio via REST risponde ``409`` indicando il nodo che sta eseguendo
  ``rtNotifyJob``;
- un'esecuzione rimasta ``STARTED`` senza aggiornamenti da più di
  ``govpay.batch.stale-threshold-minutes`` minuti, per esempio perché il nodo
  si è fermato, è considerata bloccata e viene abbandonata dal primo avvio
  successivo.

Perché il nodo indicato sia quello reale, ogni nodo deve avere un
``govpay.batch.cluster-id`` diverso (:ref:`componenti_notify_dispiegamento`).

Metriche e monitoraggio
-----------------------

Con lo scheduler interno l'health check e le metriche Prometheus rispondono
sulla porta del servizio, o su ``management.server.port`` se configurata:

.. code-block:: bash

   curl http://localhost:10001/actuator/health       # stato, compresa la connessione al database
   curl http://localhost:10001/actuator/prometheus   # metriche in formato Prometheus

Oltre alle metriche standard di Spring Boot e Spring Batch (``spring_batch_*``),
il batch pubblica le metriche di esecuzione dei job:

.. list-table::
   :header-rows: 1
   :widths: 45 55

   * - Serie
     - Cosa indica
   * - ``govpay_batch_job_seconds_*``
     - Durata ed esito (``esito``) delle esecuzioni concluse, per provenienza
       (``trigger``: ``SCHEDULED``, ``MANUAL``).
   * - ``govpay_batch_job_active_seconds_*``
     - Esecuzioni in corso e da quanto.
   * - ``govpay_batch_job_last_success_timestamp_seconds``,
       ``govpay_batch_job_last_failure_timestamp_seconds``
     - Istante dell'ultimo successo e dell'ultimo fallimento.
   * - ``govpay_batch_schedule_ticks_total``
     - Tentativi di avvio, per esito del controllo (``esito_tick``, per
       esempio ``RUNNING_ON_OTHER_NODE``).
   * - ``govpay_batch_schedule_interval_seconds``
     - Intervallo previsto tra due esecuzioni: per ``rtNotifyJob``
       ``tipo="fixedDelay"``, ``7200`` secondi di default; per ``rtSendJob``,
       se abilitato, ``tipo="cron"``, distanza tra le due prossime esecuzioni
       del cron (``60`` secondi con il default).
   * - ``govpay_batch_stale_threshold_seconds``
     - Soglia oltre la quale un'esecuzione è considerata bloccata.

Il job è nel tag ``job_name`` (``rtNotifyJob``, ``rtSendJob``). Tutte le
metriche hanno il tag ``nodo``, uguale al cluster-id del nodo, oltre ad
``application="govpay-notify-batch"``. Nel container il cluster-id è
l'indirizzo IP, quindi dopo un riavvio le serie hanno un ``nodo`` nuovo: le
query che non riguardano un nodo specifico vanno aggregate, per esempio con
``sum without (nodo, instance)``. Tag, proprietà e query PromQL per gli
allarmi sono descritti nelle `metriche di esecuzione dei batch
<https://github.com/link-it/govpay-common#metriche-di-esecuzione-dei-batch>`__
del README di govpay-common.

Esempio di configurazione di Prometheus, con gli endpoint actuator sulla porta
dedicata ``9090``:

.. code-block:: yaml

   scrape_configs:
     - job_name: govpay-notify-batch
       metrics_path: /actuator/prometheus
       static_configs:
         - targets: ["notify-batch-nodo1:9090", "notify-batch-nodo2:9090"]

Nell'esecuzione singola non c'è server HTTP e il processo termina a fine job,
prima di qualsiasi raccolta: le metriche non sono disponibili e l'esito si
ricava dall'exit code, dai log e dalle tabelle Spring Batch.
