.. _componenti_iban:

==============================================
Verifica IBAN e anagrafica Enti Creditori
==============================================

**govpay-iban-batch** è il batch che confronta gli IBAN e l'anagrafica degli
Enti Creditori registrati su pagoPA con quelli censiti in GovPay, aggiorna la
cache usata per il censimento assistito e produce un report CSV per
intermediario, inviabile via mail.

- **Repository:** https://github.com/link-it/govpay-iban-batch
- **README:** `README di govpay-iban-batch <https://github.com/link-it/govpay-iban-batch/blob/3.11.x/README.md>`__
- **Release:** https://github.com/link-it/govpay-iban-batch/releases
- **Immagine Docker:** `linkitaly/govpay-iban-batch <https://hub.docker.com/r/linkitaly/govpay-iban-batch>`_
- **Versione prevista dal rilascio:** indicata dalla variabile
  ``BATCH_IBAN_VERSION`` del file ``.env`` dell'esempio descritto in
  :ref:`inst_container`.

Ruolo
-----

Il batch esegue un solo job Spring Batch, ``ibanCheckJob``, sul database di
GovPay. Per ogni intermediario che ha il connettore di backoffice EC
configurato interroga l'API di backoffice di pagoPA per gli Enti Creditori
(*Backoffice External EC*) e svolge quattro step:

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Step
     - Cosa fa
   * - ``ibanCheckAcquisitionStep``
     - Legge gli IBAN dell'intermediario da pagoPA, li confronta con quelli
       censiti in GovPay, aggiorna la cache ``pagopa_iban_cache`` e scrive il
       report CSV dell'intermediario.
   * - ``cleanupStaleIbanCacheStep``
     - Cancella dalla cache gli IBAN che pagoPA non ha più restituito.
   * - ``ecSyncAcquisitionStep``
     - Legge gli Enti Creditori dell'intermediario da pagoPA, li confronta
       con i domini di GovPay e aggiorna la cache ``pagopa_ec_cache``.
   * - ``cleanupStaleEntiCreditoriStep``
     - Cancella dalla cache gli Enti Creditori che pagoPA non ha più
       restituito.

Ogni IBAN e ogni Ente Creditore riceve un esito: ``OK``, ``NON_CENSITO``
(assente in GovPay), ``INFO_DIVERSE`` (dati diversi) o, solo per gli IBAN,
``NON_ATTIVO``. Il dettaglio dell'elaborazione è in
:ref:`componenti_iban_esecuzione`.

Il job si avvia dallo scheduler interno (modalità di default, ogni 2 ore),
una sola volta con il profilo ``cron``, oppure a richiesta con l'API REST
``/api/batch``. Le esecuzioni sono coordinate tra più nodi tramite i metadati
Spring Batch sul database.

Il batch legge le anagrafiche di GovPay ma non le modifica: scrive solo le
due tabelle di cache e i metadati delle proprie esecuzioni.

.. warning::

   L'API REST e gli endpoint actuator non applicano autenticazione: vanno
   esposti solo sulla rete interna dei componenti GovPay.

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
     - Il batch legge ``intermediari``, ``connettori``, ``iban_accredito``,
       ``domini``, ``stazioni`` e ``configurazione``, create dagli script di
       installazione di GovPay: il batch non crea lo schema.
   * - Tabelle ``pagopa_iban_cache`` e ``pagopa_ec_cache``
     - sì
     - Cache scritte dal batch e usate dalla console per il censimento
       assistito; sono comprese nello script SQL del rilascio
       (:ref:`inst_container`).
   * - Tabelle Spring Batch
     - sì
     - Metadati delle esecuzioni (``batch_job_*``, ``batch_step_*``), usati
       anche per evitare esecuzioni concorrenti tra nodi
       (:ref:`componenti_iban_dispiegamento`).
   * - API di backoffice pagoPA per gli Enti Creditori
     - sì
     - Fonte degli IBAN e dell'anagrafica degli Enti Creditori. URL e
       autenticazione sono nel connettore di backoffice EC
       dell'intermediario; gli intermediari senza connettore sono saltati
       con un avviso nel log.
   * - Server di posta
     - no
     - Invio dei report, se abilitato. Il server è quello configurato in
       GovPay nelle Impostazioni, sezione Comunicazioni Mail.
   * - Giornale degli Eventi (:ref:`componenti_gde`)
     - no
     - Riceve gli eventi delle chiamate a pagoPA (``getAllIbans``,
       ``getBrokerInstitutions``), se il connettore del servizio Giornale
       degli Eventi è abilitato in GovPay. Un GDE non raggiungibile non
       blocca il batch.
   * - GovPay (core)
     - no
     - La proprietà ``it.govpay.batch.iban.endpoint.url`` di
       ``govpay.properties``, proposta dall'installer, indica la URL dell'API
       REST del batch (:ref:`inst_componenti_aggiuntivi`).

Cosa configurare in GovPay
--------------------------

- Il connettore **Servizio Backoffice EC** di ogni intermediario da
  verificare, con URL, ``Ocp-Apim-Subscription-Key`` ed eventuale
  autenticazione dell'API pagoPA (:ref:`govpay_configurazione_intermediari`).
  È l'unico requisito: senza connettore l'intermediario non viene verificato.
- Il connettore del servizio **Giornale degli Eventi**, nelle Impostazioni
  della console (:ref:`utente_impostazioni`), se si vogliono registrare le
  chiamate a pagoPA.
- Il server di posta, nelle Impostazioni, sezione **Comunicazioni Mail**,
  abilitato, se i report vanno inviati via mail
  (:ref:`componenti_iban_configurazione`).

La configurazione del batch è descritta in :ref:`componenti_iban_configurazione`.

.. toctree::
   :caption: Argomenti trattati:
   :maxdepth: 2

   dispiegamento
   configurazione
   docker
   esecuzione
