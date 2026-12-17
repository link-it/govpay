.. _componenti_aca:

=====================================
Archivio Centralizzato Avvisi (ACA)
=====================================

**govpay-aca-batch** è il batch che alimenta l'Archivio Centralizzato Avvisi
(ACA) di pagoPA: carica, aggiorna e annulla sul servizio GPD (Gestione
Posizioni Debitorie) le pendenze gestite da GovPay.

- **Repository:** https://github.com/link-it/govpay-aca-batch
- **README:** `README di govpay-aca-batch <https://github.com/link-it/govpay-aca-batch/blob/3.11.x/README.md>`__
- **Release:** https://github.com/link-it/govpay-aca-batch/releases
- **Immagine Docker:** `linkitaly/govpay-aca-batch <https://hub.docker.com/r/linkitaly/govpay-aca-batch>`_
- **Versione prevista dal rilascio:** indicata dalla variabile
  ``BATCH_ACA_VERSION`` del file ``.env`` dell'esempio descritto in
  :ref:`inst_container`.

Ruolo
-----

Il batch esegue un job Spring Batch, ``gpdSenderJob``, sul database di GovPay.
A ogni esecuzione individua le pendenze da pagare (``NON_ESEGUITO``) o
annullate (``ANNULLATO``), modificate negli ultimi giorni e non ancora
comunicate all'ACA dopo l'ultima modifica, e le invia al GPD:

- crea e pubblica le posizioni nuove;
- aggiorna quelle già inviate;
- riporta in ``DRAFT`` quelle annullate in GovPay.

Ogni chiamata al GPD è registrata nel Giornale degli Eventi. Il job parte da
uno scheduler interno, ogni 10 minuti per default, oppure una sola volta per
esecuzione con il profilo ``cron``, oppure a richiesta con l'API REST del
batch. Più nodi collegati allo stesso database si coordinano tramite i
metadati Spring Batch. Il funzionamento è descritto in
:ref:`componenti_aca_esecuzione`.

.. warning::

   L'API REST e gli endpoint actuator del batch non applicano
   autenticazione: vanno esposti solo sulla rete interna dei componenti
   GovPay.

Relazioni con GovPay e con gli altri componenti
-----------------------------------------------

.. list-table::
   :header-rows: 1
   :widths: 25 15 60

   * - Componente
     - Obbligatorio
     - Ruolo
   * - Database di GovPay
     - sì
     - Il batch legge le pendenze dalle viste ``v_versamenti_gpd`` e
       ``v_sng_versamenti_gpd`` e le anagrafiche da ``intermediari``,
       ``stazioni``, ``connettori`` e ``configurazione``; aggiorna
       ``versamenti.data_ultima_comunicazione_aca``. Le tabelle sono create
       dall'installazione di GovPay: il batch non crea lo schema.
   * - Viste e tabelle Spring Batch
     - sì
     - Le viste del batch e le tabelle dei metadati Spring Batch
       (``batch_job_*``, ``batch_step_*``) vanno create nel database di
       GovPay con gli script di ``sql.zip``
       (:ref:`componenti_aca_dispiegamento`).
   * - GovPay (core)
     - sì
     - Crea e modifica le pendenze e aggiorna
       ``versamenti.data_ultima_modifica_aca``, da cui il batch ricava le
       pendenze da inviare. Contiene i connettori usati dal batch e può
       avviarlo dalla console.
   * - Servizio GPD di pagoPA
     - sì
     - API ``debt-positions`` del GPD, su cui il batch crea, aggiorna e
       pubblica le posizioni debitorie. URL e autenticazione sono nel
       connettore ACA dell'intermediario.
   * - govpay-gde-api (:ref:`componenti_gde`)
     - no
     - Riceve gli eventi delle chiamate al GPD (``POST /eventi``). Un GDE non
       raggiungibile non blocca il batch.

Configurazione in GovPay
------------------------

Perché il batch funzioni vanno configurati in GovPay
(:ref:`inst_componenti_aggiuntivi`):

- **il connettore ACA dell'intermediario**: nella sezione *Servizio ACA* della
  scheda dell'intermediario (:ref:`govpay_configurazione_intermediari`) si
  indicano la URL del GPD, la ``Ocp-Apim-Subscription-Key`` e l'eventuale
  autenticazione. Il batch risale dal dominio della pendenza all'intermediario
  e da questo al connettore: se l'intermediario non ha il connettore, l'invio
  delle pendenze del dominio fallisce con l'errore ``Connettore ACA non
  configurato per l'intermediario``;
- **il connettore del Giornale degli Eventi**, facoltativo: nelle Impostazioni
  della console (:ref:`utente_impostazioni`) si abilita il connettore verso
  govpay-gde-api. Gli eventi del batch riguardano le API pagoPA e sono
  registrati secondo l'impostazione del Giornale degli Eventi per queste API;
- **l'avvio dalla console**, facoltativo: la voce *Invia posizioni debitorie
  ACA* della sezione Manutenzione (:ref:`utente_manutenzione`) richiede la
  proprietà ``it.govpay.batch.aca.endpoint.url`` di ``govpay.properties``, con
  la URL dell'API REST del batch, per esempio
  ``http://<host>:10001/api/batch``.

.. toctree::
   :caption: Argomenti trattati:
   :maxdepth: 2

   dispiegamento
   configurazione
   docker
   esecuzione
