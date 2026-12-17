.. _componenti_fdr_esecuzione:

Esecuzione ed elaborazione
==========================

Gli esempi usano un batch in ascolto su ``http://localhost:10001`` (container);
con il jar la porta è quella di ``server.port`` e con il war la base è
``http://<host>:<porta>/govpay-fdr-batch``. I dati negli esempi sono fittizi.

Di norma il job è avviato dallo scheduler interno e dalla console di GovPay,
che usa l'API REST del batch; le chiamate dirette servono per verifiche, per
forzare un'acquisizione o per integrare il batch in altri strumenti.

Modalità di esecuzione
----------------------

.. list-table::
   :header-rows: 1
   :widths: 20 30 50

   * - Modalità
     - Come si attiva
     - Comportamento
   * - Scheduler interno
     - default, senza profili; è l'unica modalità del war
     - Il processo resta attivo, esegue il job subito dopo l'avvio
       (``scheduler.initialDelayString``) e poi ogni
       ``scheduler.fdrAcquisitionJob.fixedDelayString`` ms, contati dalla fine
       dell'esecuzione precedente; espone API REST e actuator.
   * - Esecuzione singola
     - ``--spring.profiles.active=cron``; nel container
       ``GOVPAY_FDR_BATCH_USA_CRON=true``
     - Esegue il job una volta e termina, senza server HTTP: la
       pianificazione è affidata a un cron esterno.

Con ``govpay.batch.enabled=false`` lo scheduler interno non avvia il job, ma
il processo resta attivo e il job si può avviare via REST.

Codici di uscita dell'esecuzione singola:

.. list-table::
   :header-rows: 1
   :widths: 15 85

   * - Codice
     - Quando
   * - ``0``
     - Il job è terminato ``COMPLETED``, oppure era già in esecuzione su un
       altro nodo o sullo stesso nodo e non è stato avviato.
   * - ``1``
     - Il job è terminato con un altro stato (``FAILED``, ``STOPPED``, ...),
       non è stato possibile avviarlo o non è stato possibile superare
       un'esecuzione bloccata.

Il motivo si legge nei log; con l'esecuzione singola non ci sono metriche,
perché il processo termina prima di qualsiasi raccolta.

Avvio manuale via REST
----------------------

Con lo scheduler interno il batch espone sotto ``/api/batch`` l'API comune ai
batch GovPay. Non ha autenticazione: va esposta solo sulla rete interna.

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - Metodo e path
     - Descrizione
   * - ``GET /api/batch/run``
     - Avvia il job in modo asincrono: ``202``, oppure ``409`` se è già in
       avvio o in esecuzione.
   * - ``GET /api/batch/run?force=true``
     - Avvia il job anche se risulta un'esecuzione in corso, che viene
       terminata forzatamente.
   * - ``GET /api/batch/status``
     - Stato corrente del job.
   * - ``GET /api/batch/lastExecution``
     - Ultima esecuzione conclusa.
   * - ``GET /api/batch/nextExecution``
     - Prossima esecuzione stimata.
   * - ``GET /api/batch/info``
     - Nome e descrizione del batch.
   * - ``GET /api/batch/executions``
     - Elenco paginato delle esecuzioni.
   * - ``GET /api/batch/executions/{executionId}``
     - Dettaglio di un'esecuzione.
   * - ``DELETE /api/batch/executions/{executionId}``
     - Richiede l'arresto di un'esecuzione: ``202``, ``404`` se non esiste,
       ``409`` se non è in corso.
   * - ``GET /api/batch/cache/clear``
     - Svuota la cache dei connettori e dei client verso pagoPA.

Avvio:

.. code-block:: bash

   curl -i http://localhost:10001/api/batch/run

.. code-block:: text

   HTTP/1.1 202

Se il job è già in esecuzione, la risposta è un errore in formato
``application/problem+json``:

.. code-block:: json

   {
     "title": "Conflitto",
     "status": 409,
     "detail": "Il job fdrAcquisitionJob è già in esecuzione (JobExecution ID: 42, Cluster: 172.18.0.7). Usa il parametro force=true per terminarlo forzatamente."
   }

``force=true`` va usato solo se l'esecuzione in corso è davvero bloccata: un
job fermo da più di ``govpay.batch.stale-threshold-minutes`` minuti viene
comunque superato in automatico al successivo avvio.

Stato corrente:

.. code-block:: bash

   curl http://localhost:10001/api/batch/status

.. code-block:: json

   {
     "running": true,
     "executionId": 42,
     "clusterId": "172.18.0.7",
     "startTime": "2026-12-16T10:00:00.123",
     "runningSeconds": 95,
     "status": "STARTED",
     "currentStep": "fdrHeadersAcquisitionStep"
   }

Senza esecuzioni in corso la risposta è ``{"running": false}``.

Ultima esecuzione e prossima esecuzione:

.. code-block:: bash

   curl http://localhost:10001/api/batch/lastExecution
   curl http://localhost:10001/api/batch/nextExecution

.. code-block:: json

   {
     "executionId": 41,
     "clusterId": "172.18.0.7",
     "startTime": "2026-12-16T08:00:00.101",
     "endTime": "2026-12-16T08:03:12.450",
     "durationSeconds": 192,
     "status": "COMPLETED",
     "exitCode": "COMPLETED",
     "triggerType": "SCHEDULED"
   }

.. code-block:: json

   {
     "schedulingMode": "scheduler",
     "nextExecutionTime": "2026-12-16T10:03:12.450",
     "intervalMillis": 7200000,
     "intervalFormatted": "2 ore",
     "lastCompletedTime": "2026-12-16T08:03:12.450"
   }

``triggerType`` vale ``SCHEDULED`` per gli avvii dello scheduler e ``MANUAL``
per quelli via REST.

Storico delle esecuzioni, con i parametri ``stato`` (uno o più stati Spring
Batch separati da virgola), ``dataInizioMin`` e ``dataInizioMax`` (data e ora
con offset), ``page`` (da ``1``), ``limit`` (default ``10``) e ``total``
(``true`` per avere anche il numero totale di risultati e di pagine):

.. code-block:: bash

   curl 'http://localhost:10001/api/batch/executions?stato=FAILED&limit=5'

.. code-block:: json

   {
     "results": [
       {
         "executionId": 37,
         "status": "FAILED",
         "startTime": "2026-12-15T22:00:00.087",
         "endTime": "2026-12-15T22:00:41.310",
         "triggerType": "SCHEDULED"
       }
     ],
     "page": 1,
     "limit": 5,
     "hasNextPage": false
   }

Dopo aver modificato un connettore in GovPay con la cache attiva
(``govpay.client.cache.enabled=true``):

.. code-block:: bash

   curl http://localhost:10001/api/batch/cache/clear

.. code-block:: text

   Cache connettori svuotata

Elaborazione
------------

Acquisizione incrementale
~~~~~~~~~~~~~~~~~~~~~~~~~

Per ogni dominio abilitato il batch chiama l'API ``organizations`` del
servizio FDR di pagoPA:

.. list-table::
   :header-rows: 1
   :widths: 25 75

   * - Step
     - Chiamata
   * - headers
     - ``GET /organizations/{organizationId}/fdrs?publishedGt=...``, con
       paginazione (``govpay.batch.page-size``).
   * - metadata
     - ``GET /organizations/{organizationId}/fdrs/{fdr}/revisions/{revision}/psps/{pspId}``.
   * - payments
     - ``GET /organizations/{organizationId}/fdrs/{fdr}/revisions/{revision}/psps/{pspId}/payments``,
       con paginazione.

La data di partenza (``publishedGt``) è la data di pubblicazione più recente
tra i flussi del dominio già in ``fr``; per un dominio senza flussi si chiede
l'elenco completo. Se la data è più vecchia della finestra accettata da pagoPA
(``govpay.batch.published-gt-max-age-days``) si applica
``govpay.batch.published-gt-stale-strategy``.

Un flusso già presente in ``fr`` con la stessa revisione non viene
riacquisito, né in ``fr_temp`` né prima del salvataggio. Una nuova revisione
dello stesso flusso viene salvata e le righe precedenti sono marcate
obsolete.

Le chiamate a pagoPA sono eseguite al massimo ``govpay.batch.max-retries``
volte per errori HTTP o di rete; un dominio che continua a fallire nello step
headers viene saltato senza fermare gli altri.

Riconciliazione e controlli
~~~~~~~~~~~~~~~~~~~~~~~~~~~

Ogni pagamento del flusso diventa una riga di ``rendicontazioni``, collegata
quando possibile al pagamento (``pagamenti``) e alla pendenza
(``singoli_versamenti``) di GovPay. Lo stato della rendicontazione è:

.. list-table::
   :header-rows: 1
   :widths: 25 75

   * - Stato
     - Quando
   * - ``OK``
     - Nessuna anomalia.
   * - ``ANOMALA``
     - Anomalie sul singolo pagamento, per esempio importo diverso, pagamento
       non trovato, rendicontazione duplicata nel flusso.
   * - ``ALTRO_INTERMEDIARIO``
     - Il pagamento non è in GovPay e lo IUV non è tra quelli generati da
       GovPay per il dominio: la posizione è gestita da un altro
       intermediario.

Il flusso è ``ACCETTATA``, oppure ``ANOMALA`` se la somma degli importi o il
numero dei pagamenti non corrispondono alla testata o se una rendicontazione
riferisce più pagamenti. Le anomalie sono salvate con il loro codice in
``fr.descrizione_stato`` e ``rendicontazioni.anomalie``.

Acquisizione da file system
~~~~~~~~~~~~~~~~~~~~~~~~~~~

Canale alternativo alle API pagoPA, disabilitato di default
(``govpay.fdr.input.enabled``): i flussi depositati come file JSON o XML in
``govpay.fdr.input.dir`` sono acquisiti all'inizio di ogni esecuzione del job,
prima dell'interrogazione di pagoPA, con la stessa persistenza,
riconciliazione e gestione delle anomalie.

È una **procedura di emergenza**, pensata per i flussi usciti dalla finestra
di ricerca di pagoPA (30 giorni), per i tracciati forniti direttamente dal PSP
o dall'Ente e per sanare disallineamenti senza interventi manuali sul
database. Se la directory non è configurata, non esiste o è vuota, lo step non
fa nulla, non crea directory e non fallisce.

**Formato JSON** (ogni estensione diversa da ``.xml``): la risposta della GET
puntuale sul flusso
(``/organizations/{organizationId}/fdrs/{fdr}/revisions/{revision}/psps/{pspId}``)
con in più l'elenco dei pagamenti nel campo ``payments``, cioè l'unione dei
due endpoint pagoPA. Le date sono accettate sia come stringa ISO sia come
secondi dall'epoch; i campi non riconosciuti sono ignorati.

.. code-block:: json

   {
     "fdr": "2026-12-15ABI01234-B6FXC00000000001",
     "fdrDate": "2026-12-15T09:30:00Z",
     "revision": 1,
     "published": "2026-12-15T09:45:00Z",
     "status": "PUBLISHED",
     "sender": { "type": "BIC_CODE", "pspId": "ABI01234", "pspName": "BANCA DI ESEMPIO" },
     "receiver": { "organizationId": "01234567890", "organizationName": "COMUNE DI ESEMPIO" },
     "regulation": "Bonifico SEPA-01234-B6FXC",
     "regulationDate": "2026-12-15",
     "computedTotPayments": 1,
     "computedSumPayments": 70.43,
     "payments": [
       {
         "index": 1,
         "iuv": "01000000000012345",
         "iur": "8c1d4c6cf55a42108cc8820456031b0f",
         "pay": 70.43,
         "payDate": "2026-12-14T00:00:00Z",
         "payStatus": "EXECUTED",
         "idTransfer": 1
       }
     ]
   }

Se ``totPayments`` e ``sumPayments`` sono assenti si usano
``computedTotPayments`` e ``computedSumPayments``, così i controlli di
quadratura restano attivi.

**Formato XML** (file ``.xml``): il tracciato ``ctFlussoRiversamento``
(namespace ``http://www.digitpa.gov.it/schemas/2011/Pagamenti/``, schema
``FlussoRiversamento_1_0_4.xsd``), con o senza prefisso del namespace. Il file
è validato sull'XSD, a meno di ``govpay.fdr.input.xml.validate=false``; DTD ed
entità esterne non sono ammessi.

.. list-table::
   :header-rows: 1
   :widths: 45 55

   * - Dato XML
     - Campo del flusso
   * - ``identificativoFlusso``
     - Identificativo del flusso.
   * - ``dataOraFlusso``
     - Data e ora del flusso; senza offset è intesa nel fuso
       ``spring.jackson.time-zone``.
   * - ``identificativoUnivocoRegolamento``, ``dataRegolamento``,
       ``codiceBicBancaDiRiversamento``
     - Dati del riversamento.
   * - ``istitutoMittente``
     - PSP (``codiceIdentificativoUnivoco``, ``denominazioneMittente``).
   * - ``istitutoRicevente``
     - Dominio (``codiceIdentificativoUnivoco``, ``denominazioneRicevente``).
   * - ``numeroTotalePagamenti``, ``importoTotalePagamenti``
     - Totali dichiarati, usati nei controlli di quadratura.
   * - ``datiSingoliPagamenti``
     - Pagamenti: esito ``0``, ``3``, ``4``, ``8``, ``9`` come ``EXECUTED``,
       ``REVOKED``, ``STAND_IN``, ``STAND_IN_NO_RPT``, ``NO_RPT``;
       ``indiceDatiSingoloPagamento`` assente vale 1.

Il tracciato XML non contiene la **revisione**: il batch la calcola dalla base
dati. Vale 1 se il flusso (dominio, identificativo, PSP) non è in ``fr``,
altrimenti è l'ultima revisione acquisita + 1, che rende obsolete le
precedenti come per i flussi scaricati da pagoPA. Depositare l'XML di un
flusso già acquisito crea quindi una nuova revisione anche se il contenuto è
identico. Restano vuoti stato, data di pubblicazione (il flusso non sposta
l'acquisizione incrementale da pagoPA), intermediario e canale del PSP.

L'XSD ammette solo importi positivi: un flusso con pagamenti revocati a
importo negativo è scartato dalla validazione e va acquisito con
``govpay.fdr.input.xml.validate=false``.

**Ciclo di vita dei file**: un file non viene mai cancellato.

.. list-table::
   :header-rows: 1
   :widths: 55 45

   * - Esito
     - Destinazione
   * - Flusso acquisito
     - ``processed-dir``, con il nome originale.
   * - Flusso JSON già presente in ``fr`` con la stessa revisione
     - ``processed-dir``, senza reinserimento.
   * - File malformato, XML non valido sull'XSD, dominio non censito o non
       abilitato, scrittura fallita
     - ``error-dir``, con un ``.error.txt`` che contiene il motivo.

Le directory di archiviazione sono create solo quando c'è un file da
archiviare. Un file ancora in copia può essere preso in carico a metà e
scartato come malformato: conviene copiarlo con un'estensione non configurata
(per esempio ``flusso.xml.tmp``) e rinominarlo a copia finita.

**Tracciamento**: ogni file produce un evento GDE
``ACQUISIZIONE_FLUSSO_FILE_SYSTEM`` di categoria ``INTERNO``, con esito ``OK``
per i flussi acquisiti e i duplicati e ``KO`` per gli scarti. Per i flussi
acquisiti il dettaglio dell'esito riporta il formato del file e, per l'XML, la
revisione calcolata, per esempio ``Acquisito flusso con 3 rendicontazioni
(formato XML, revisione 1 calcolata)``.

Eventi sul Giornale degli Eventi
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Se il connettore del Giornale degli Eventi è abilitato in GovPay, ogni
chiamata a pagoPA produce un evento con componente ``API_PAGOPA``, categoria
``INTERFACCIA`` e ruolo ``CLIENT``. Il tipo di evento è l'operazione
chiamata: ``IOrganizationsController_getAllPublishedFlows``,
``IOrganizationsController_getSinglePublishedFlow`` o
``IOrganizationsController_getPaymentsFromPublishedFlow``. Gli eventi sono
inviati in modo asincrono e sono consultabili dalla console
(:ref:`componenti_gde`).

Più nodi
--------

Il batch può girare su più nodi collegati allo stesso database: i metadati
Spring Batch impediscono che ``fdrAcquisitionJob`` parta su un nodo mentre è
in esecuzione su un altro. Un tentativo di avvio su un secondo nodo viene
registrato nelle metriche con ``esito_tick="RUNNING_ON_OTHER_NODE"``.

Ogni nodo deve avere un ``govpay.batch.cluster-id`` diverso, altrimenti
un'esecuzione in corso altrove è attribuita al nodo corrente e log, API e
metriche non indicano il nodo reale. Se la proprietà non è impostata, il
valore è il nome dell'host: la variabile d'ambiente ``HOSTNAME`` se è passata
alla JVM, altrimenti il nome restituito dal sistema operativo, e solo se
nessuno dei due è disponibile ``GovPay-Batch``, uguale su tutti i nodi. Sulle
macchine con un nome host distinto non serve configurare nulla; altrimenti va
impostato un valore per nodo, con la variabile ``GOVPAY_BATCH_CLUSTER_ID`` o
con la proprietà:

.. code-block:: bash

   java ... -Dgovpay.batch.cluster-id=fdr-batch-nodo1 -jar govpay-fdr-batch.jar

Nel container il valore è l'indirizzo IP, impostato dall'entrypoint
(:ref:`componenti_fdr_docker`).

Con l'acquisizione da file system la directory dei flussi può essere
condivisa tra i nodi. Ogni nodo prende in carico un file rinominandolo in
``<nome>.<cluster-id>.processing`` con una move atomica: per questo il
cluster-id deve essere diverso su ogni nodo e valido in un nome di file, senza
``/`` o altri caratteri riservati; nome dell'host e indirizzo IP lo sono. Se la
rinomina fallisce il file è di un altro nodo e viene ignorato. Un file rimasto
con quel suffisso indica un nodo terminato durante l'elaborazione: l'operatore
può rinominarlo per rimetterlo in coda. Due XML dello stesso flusso elaborati
nello stesso momento da nodi diversi calcolano la stessa revisione: il secondo
viene scartato per violazione del vincolo su ``fr`` e può essere rimesso in
coda.

Monitoraggio
------------

Con lo scheduler interno gli endpoint actuator rispondono di default sulla
porta del servizio:

.. code-block:: bash

   curl http://localhost:10001/actuator/health       # stato, compresa la connessione al database
   curl http://localhost:10001/actuator/prometheus   # metriche in formato Prometheus

Il servizio non ha autenticazione, quindi anche ``/actuator/prometheus``
risponde a chiunque raggiunga la porta. In produzione conviene spostare gli
endpoint actuator su una porta dedicata con ``management.server.port`` (nel
container ``MANAGEMENT_SERVER_PORT``), raggiungibile solo dalla rete di
monitoraggio.

A fine esecuzione il batch scrive nel log un riepilogo con i flussi acquisiti,
scartati e in errore per step.

Metriche del batch
~~~~~~~~~~~~~~~~~~

Oltre alle metriche standard di Spring Boot e Spring Batch (``spring_batch_*``)
sono pubblicate le metriche di esecuzione dei job:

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
     - Intervallo previsto tra due esecuzioni (``tipo="fixedDelay"``,
       ``7200`` secondi di default).
   * - ``govpay_batch_stale_threshold_seconds``
     - Soglia oltre la quale un'esecuzione è considerata bloccata.

Il job è nel tag ``job_name`` (``fdrAcquisitionJob``). Tutte le metriche hanno
il tag ``nodo``, uguale al cluster-id del nodo, oltre ad
``application="govpay-fdr-batch"``. Nel container il cluster-id è l'indirizzo
IP, quindi dopo un riavvio le serie hanno un ``nodo`` nuovo: le query che non
riguardano un nodo specifico vanno aggregate, per esempio
``sum without (nodo, instance)``. Elenco completo dei tag, proprietà e query
PromQL per gli allarmi:
`metriche di esecuzione dei batch <https://github.com/link-it/govpay-common#metriche-di-esecuzione-dei-batch>`__
nel README di govpay-common.

Esempio di configurazione di Prometheus, con la porta dedicata ``9090``:

.. code-block:: yaml

   scrape_configs:
     - job_name: govpay-fdr-batch
       metrics_path: /actuator/prometheus
       static_configs:
         - targets: ["fdr-batch-nodo1:9090", "fdr-batch-nodo2:9090"]

Con l'esecuzione singola (profilo ``cron``) non c'è server HTTP e il processo
termina a fine job: l'esito si ricava dal codice di uscita, dai log e dalle
tabelle Spring Batch.
