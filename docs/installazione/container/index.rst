.. _inst_container:

Installazione su container
==========================

In alternativa al dispiegamento su application server descritto nelle sezioni
precedenti, GovPay può essere installato in container. Tutti i componenti del
prodotto sono distribuiti come immagini Docker sul registro pubblico
`linkitaly <https://hub.docker.com/u/linkitaly>`_, e possono essere orchestrati
con un unico file Docker Compose.

Questa modalità non sostituisce la procedura guidata di installazione: la
configurazione dei componenti avviene per variabili d'ambiente, e la creazione
dello schema del database è a carico di chi installa, come descritto più avanti.

Componenti dell'ambiente
------------------------

L'esempio allegato avvia l'insieme completo dei componenti previsti dal
rilascio:

.. list-table::
   :header-rows: 1
   :widths: 25 75

   * - Componente
     - Ruolo
   * - ``postgres``
     - Base dati, condivisa da tutti i componenti.
   * - ``core``
     - GovPay: API di integrazione, colloquio con il Nodo dei Pagamenti,
       console di backoffice.
   * - ``console`` e ``console-api``
     - Cruscotto di gestione e le API che lo servono.
   * - ``govpay-gde``
     - Giornale degli eventi (:ref:`componenti_gde`). I batch non partono
       finché non risponde, per non perdere gli eventi dei primi cicli.
   * - ``govpay-stampe``
     - Produzione in PDF di avvisi e ricevute per i componenti esterni (:ref:`componenti_stampe`).
   * - ``govpay-aca``
     - Invio delle posizioni debitorie all'Archivio Centralizzato Avvisi (GPD) di pagoPA (:ref:`componenti_aca`).
   * - ``govpay-fdr``
     - Acquisizione dei flussi di rendicontazione (:ref:`componenti_fdr`).
   * - ``govpay-iban``
     - Verifica degli IBAN e dell'anagrafica degli enti su pagoPA (:ref:`componenti_iban`).
   * - ``govpay-maggioli-jppa``
     - Notifica delle ricevute al gateway Maggioli JPPA (:ref:`componenti_maggioli`).
   * - ``govpay-notify``
     - Notifica alle applicazioni dell'ente delle rendicontazioni senza
       pagamento e, se abilitata, spedizione delle ricevute (:ref:`componenti_notify`).
   * - ``govpay-rt``
     - Recupero delle ricevute telematiche da pagoPA (:ref:`componenti_rt`).

Preparazione
------------

Copiare in una directory di lavoro i due file allegati a questa pagina,
``docker-compose.yml`` e ``.env``, e crearvi accanto due sottodirectory:

**1. Lo schema del database, in** ``initdb/``

Lo script SQL completo del rilascio è pubblicato come asset
``govpay-sql-<versione>.zip`` della release di GovPay su GitHub. Contiene, per
ciascun dialetto supportato, uno script di installazione da zero e uno di
aggiornamento da una versione precedente. Estrarre lo script di installazione
per il proprio dialetto e depositarlo in ``initdb/``:

::

   unzip govpay-sql-3.10.0.zip
   cp govpay-3.10.0-install-postgresql.sql initdb/

Quello script contiene lo schema del core, le tabelle dei componenti e le
tabelle dei metadati di Spring Batch usate dai batch, già deduplicate e
nell'ordine corretto di applicazione. PostgreSQL esegue il contenuto di
``initdb/`` una sola volta, alla creazione del volume dati: per riapplicarlo
occorre rimuovere il volume.

**2. Il driver JDBC, in** ``jdbc-drivers/``

Nessuna immagine, core compreso, include il driver JDBC: lo caricano da
``/opt/jdbc-drivers``, dove il file di esempio monta la directory
``jdbc-drivers/``. Va depositato il driver del proprio database: per PostgreSQL
quello pubblicato su https://jdbc.postgresql.org/download/; per Oracle quello
scaricato dal sito del produttore, perché non è redistribuibile.

**3. L'utenza del batch di recupero delle ricevute**

govpay-rt-batch consegna al core le ricevute recuperate sul percorso
``/internal`` delle API pagoPA, con autenticazione Basic. Le credenziali sono
indicate in ``.env`` da ``GOVPAY_BATCH_USER`` e ``GOVPAY_BATCH_PASSWORD``:
l'utenza va creata in anagrafica prima di avviare l'ambiente, e la password va
cambiata rispetto al valore di esempio.

**4. Configurazione in GovPay**

Dopo il primo avvio, dalla console:

- configurare nelle Impostazioni il connettore del servizio Giornale degli
  Eventi con la URL ``http://govpay-gde:10002``: i batch inviano i propri
  eventi a quel servizio;
- configurare i connettori dell'intermediario usati dai batch (ACA, FR,
  Recupero RT, backoffice EC), descritti in :ref:`inst_componenti_aggiuntivi`;
- configurare la posta elettronica nelle Impostazioni, se servono le
  comunicazioni via email: il server SMTP non si imposta con variabili
  d'ambiente.

Avvio
-----

::

   docker compose up -d
   docker compose ps

Al termine dell'avvio, che richiede qualche minuto perché il core attende il
database e i batch attendono il giornale degli eventi, i servizi sono
raggiungibili sulle porte indicate in ``.env``: il core su
``http://localhost:8080`` e la console su ``http://localhost:8081``.

Ogni servizio scrive i propri log sullo standard output, letto da
``docker compose logs <servizio>``, e in una propria directory
(``/var/log/govpay`` per il core, ``/var/log/govpay-<componente>`` per gli
altri), montata dal file di esempio su un volume dedicato.

Versioni
--------

Le versioni delle immagini sono raccolte nel file ``.env``, una per componente,
e sono quelle previste dal rilascio. Per i componenti che portano struttura di
database corrispondono a quelle dichiarate in
``src/main/resources/db/release-components.env`` del progetto ``govpay``, che
registra la composizione del rilascio ed è aggiornato nello stesso commit che
porta la versione del core.

Aggiornando l'ambiente a un rilascio successivo vanno cambiate le versioni in
``.env`` e applicato lo script di aggiornamento del dialetto in uso, contenuto
nello stesso asset ``govpay-sql-<versione>.zip``.

File di esempio
---------------

.. literalinclude:: esempio/docker-compose.yml
   :language: yaml
   :caption: docker-compose.yml

.. literalinclude:: esempio/.env
   :language: bash
   :caption: .env
