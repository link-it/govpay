.. _componenti_maggioli:

=======================================
Notifica delle ricevute a Maggioli JPPA
=======================================

**govpay-maggioli-jppa** è il batch che notifica al gateway pagamenti Maggioli
JPPA le ricevute di pagamento registrate in GovPay e, se richiesto, produce un
tracciato di esito in CSV e lo invia per email.

- **Repository:** https://github.com/link-it/govpay-maggioli-jppa
- **README:** `README di govpay-maggioli-jppa <https://github.com/link-it/govpay-maggioli-jppa/blob/3.11.x/README.md>`__
- **Release:** https://github.com/link-it/govpay-maggioli-jppa/releases
- **Immagine Docker:** `linkitaly/govpay-maggioli-jppa <https://hub.docker.com/r/linkitaly/govpay-maggioli-jppa>`_
- **Versione prevista dal rilascio:** indicata dalla variabile
  ``BATCH_MAGGIOLI_VERSION`` del file ``.env`` dell'esempio descritto in
  :ref:`inst_container`.

Ruolo
-----

Il batch esegue un job Spring Batch, ``maggioliJppaNotificationJob``, sul
database di GovPay. Per ogni dominio abilitato nella tabella ``jppa_config``
cerca le ricevute di pagamento (RT) positive arrivate dopo l'ultima già
notificata e le invia, una per una, all'API REST del gateway Maggioli JPPA:

.. list-table::
   :header-rows: 1
   :widths: 25 15 35 25

   * - Chiamata
     - Quando
     - Cosa invia
     - Cosa riceve
   * - ``POST <URL>/rest/login``
     - prima di ogni notifica
     - ``idMessaggio`` (UUID), ``identificativoEnte`` (codice del dominio),
       ``username`` e ``password`` del connettore.
     - Il token, usato come ``Authorization: Bearer <token>`` nella chiamata
       successiva.
   * - ``POST <URL>/rest/notifiche/v2/pagamenti``
     - per ogni ricevuta
     - ``identificativoDominioEnteCreditore``, ``base64Ricevuta`` (XML della RT
       in Base64) e ``datiAccertamento``, ricavati dalla contabilità delle voci
       della pendenza.
     - ``esito``, ``warningMessages``, ``errorMessages``.

``<URL>``, utente e password non sono proprietà del batch: sono nel connettore
Maggioli JPPA del dominio, configurato dalla console di GovPay. Il client è
generato dalla specifica
`maggioli-api.json <https://github.com/link-it/govpay-maggioli-jppa/blob/3.11.x/src/main/resources/openapi/maggioli-api.json>`__
(API Gateway Pagamenti di Maggioli, versione 4.44.0), di cui il batch usa solo
le due operazioni sopra.

Alla fine di ogni dominio il batch aggiorna la data dell'ultima ricevuta
notificata e, se il connettore lo prevede, spedisce per email il tracciato di
esito. Login e notifiche sono registrati nel Giornale degli Eventi.

Il job si avvia da uno scheduler interno (modalità di default), una sola volta
con il profilo ``cron``, oppure a richiesta con l'API REST del batch
(:ref:`componenti_maggioli_esecuzione`).

.. warning::

   L'API REST del batch e gli endpoint actuator non applicano autenticazione:
   vanno esposti solo sulla rete interna dei componenti GovPay.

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
     - Il batch legge ``jppa_config`` (domini abilitati, connettore, data
       dell'ultima RT notificata), ``rpt``, ``versamenti``,
       ``singoli_versamenti``, ``connettori`` e ``configurazione`` e aggiorna
       ``jppa_config.data_ultima_rt``. Queste tabelle sono create dagli script
       di installazione di GovPay.
   * - Tabella ``jppa_notifiche`` e tabelle Spring Batch
     - sì
     - Tabella di lavoro del batch e metadati delle esecuzioni, usati anche per
       evitare esecuzioni concorrenti tra nodi. Gli script sono nel pacchetto
       ``sql.zip`` della release e l'immagine Docker può crearle all'avvio
       (:ref:`componenti_maggioli_dispiegamento`).
   * - GovPay (core)
     - sì
     - Riceve le RT da pagoPA e le registra in ``rpt``: è la sorgente delle
       ricevute che il batch notifica. Può avviare il batch e leggerne lo stato
       tramite la Base URL indicata all'installazione.
   * - Gateway pagamenti Maggioli JPPA
     - sì
     - Riceve login e notifiche di pagamento.
   * - govpay-gde-api
     - no
     - Riceve gli eventi di login e di notifica (componente
       ``API_MAGGIOLI_JPPA``), se il servizio Giornale degli Eventi è abilitato
       in GovPay (:ref:`componenti_gde`). Un GDE non raggiungibile non blocca
       il batch.
   * - Server SMTP
     - no
     - Spedisce il tracciato di esito, se previsto dal connettore. Il server è
       quello delle Comunicazioni Mail configurate in GovPay (riga
       ``mail_batch`` della tabella ``configurazione``), non una proprietà del
       batch.

Configurazione in GovPay
------------------------

Perché il batch funzioni, in GovPay vanno configurati:

- **il connettore Maggioli JPPA** di ogni dominio da notificare, con URL,
  credenziali e invio del tracciato di esito
  (:ref:`govpay_configurazione_connettori_jppa`);
- **la Base URL del batch**, per l'avvio manuale e la lettura dello stato da
  GovPay: proprietà ``it.govpay.batch.maggioli.endpoint.url`` di
  ``govpay.properties``, proposta dall'installer come
  ``http://localhost:10007/api/batch`` (:ref:`inst_componenti_aggiuntivi`);
- facoltativamente, **il servizio Giornale degli Eventi** e le **Comunicazioni
  Mail** nelle Impostazioni della console (:ref:`utente_impostazioni`), per la
  registrazione degli eventi e la spedizione del tracciato di esito.

I dettagli sono in :ref:`componenti_maggioli_configurazione`.

.. toctree::
   :caption: Argomenti trattati:
   :maxdepth: 2

   dispiegamento
   configurazione
   docker
   esecuzione
