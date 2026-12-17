.. _componenti_portal:

==================================
Portale dei pagamenti (Portal API)
==================================

**govpay-portal-api** è il servizio REST del portale dei pagamenti di GovPay:
è il backend del frontend `govpay-portal <https://github.com/link-it/govpay-portal>`_,
con cui il cittadino consulta le proprie pendenze, esegue pagamenti spontanei
e scarica avvisi e ricevute.

- **Repository:** https://github.com/link-it/govpay-portal-api
- **README:** `README di govpay-portal-api <https://github.com/link-it/govpay-portal-api/blob/3.11.x/README.md>`__
- **Release:** https://github.com/link-it/govpay-portal-api/releases
- **Immagine Docker:** `linkitaly/govpay-portal-api <https://hub.docker.com/r/linkitaly/govpay-portal-api>`_
- **Specifica delle API:** `openapi.yaml <https://github.com/link-it/govpay-portal-api/blob/3.11.x/src/main/resources/openapi.yaml>`__
- **Versione:** per GovPay 3.11 serve la linea ``2.1`` del componente, che non
  ha ancora una release: fino alla prima release si usa l'immagine di sviluppo
  ``linkitaly/govpay-portal-api-dev`` (:ref:`componenti_portal_docker`). Le
  release ``2.0.x`` sono della linea 3.10 e non sono compatibili con GovPay 3.11. Il
  componente non porta struttura di database e non compare nel file ``.env``
  dell'esempio descritto in :ref:`inst_container`.

Ruolo
-----

Il servizio espone al portale le anagrafiche degli Enti Creditori e le
pendenze presenti nel database di GovPay. Le letture vanno direttamente sul
database e usano il modello v3 delle pendenze, tramite le entità della
libreria `govpay-common-pendenze <https://github.com/link-it/govpay-common-pendenze>`_;
la creazione delle pendenze passa dall'API Pendenze di GovPay e i PDF
di avvisi e ricevute sono prodotti da
govpay-stampe-api (:ref:`componenti_stampe`).

.. list-table::
   :header-rows: 1
   :widths: 20 37 13 30

   * - Operazione
     - Metodo e path
     - Accesso
     - Descrizione
   * - ``login``
     - ``GET /login``
     - autenticato
     - Crea la sessione e restituisce il profilo dell'utente.
   * - ``loginWithRedirect``
     - ``GET /login/{urlID}``
     - autenticato
     - Crea la sessione e redirige alla URL configurata per ``urlID``.
   * - ``getProfilo``
     - ``GET /profilo``
     - autenticato
     - Profilo dell'utente in sessione.
   * - ``logout``
     - ``GET /logout``
     - autenticato
     - Chiude la sessione.
   * - ``logoutWithRedirect``
     - ``GET /logout/{urlID}``
     - autenticato
     - Chiude la sessione e redirige alla URL configurata per ``urlID``.
   * - ``findDomini``
     - ``GET /domini``
     - pubblico
     - Enti Creditori.
   * - ``getDominio``
     - ``GET /domini/{idDominio}``
     - pubblico
     - Dettaglio di un Ente Creditore.
   * - ``getLogo``
     - ``GET /domini/{idDominio}/logo``
     - pubblico
     - Logo dell'Ente Creditore.
   * - ``findTipiPendenza``
     - ``GET /domini/{idDominio}/tipiPendenza``
     - pubblico
     - Tipi pendenza dell'Ente pagabili dal portale.
   * - ``getTipoPendenza``
     - ``GET /domini/{idDominio}/tipiPendenza/{idTipoPendenza}``
     - pubblico
     - Dettaglio del tipo pendenza, con la definizione del form di pagamento
       spontaneo.
   * - ``findPendenze``
     - ``GET /pendenze/{idDominio}``
     - autenticato
     - Pendenze delle opzioni di pagamento di cui l'utente (codice fiscale) è
       debitore.
   * - ``getPendenza``
     - ``GET /pendenze/{idDominio}/{numeroAvviso}``
     - autenticato
     - Dettaglio di una pendenza dell'utente.
   * - ``addPendenza``
     - ``POST /pendenze/{idDominio}/{idTipoPendenza}``
     - pubblico, con hardening
     - Crea una pendenza di pagamento spontaneo dai dati del form.
   * - ``getAvviso``
     - ``GET /pendenze/{idDominio}/{numeroAvviso}/avviso``
     - pubblico, con hardening
     - Avviso di pagamento, in JSON o PDF.
   * - ``getRt``
     - ``GET /pendenze/{idDominio}/{numeroAvviso}/ricevuta``
     - pubblico
     - Ricevuta di pagamento, in JSON o PDF.

Le operazioni pubbliche rispondono anche alle richieste autenticate. Il
servizio non gestisce direttamente SPID o CIE: l'utente è autenticato da un
reverse proxy che inoltra i suoi dati in header HTTP
(:ref:`componenti_portal_configurazione`).

.. warning::

   Una richiesta con l'header del codice fiscale valorizzato è considerata
   autenticata. Il servizio va quindi esposto **solo** al reverse proxy che
   gestisce l'autenticazione, mai direttamente ai client.

Il servizio non chiama i servizi pagoPA: legge dal database le ricevute che
GovPay ha ricevuto da pagoPA e le converte nel formato di stampa.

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
     - Schema 3.11.0 o successivo. Il servizio legge enti, unità operative,
       IBAN, tipi pendenza, tributi, applicazioni, posizioni debitorie
       (``documenti``), debitori (``debitori``, ``pd_debitori``), opzioni di
       pagamento (``opzioni_pagamento``), pendenze, ricevute, connettori e
       configurazione. Non scrive e non crea lo schema, che è creato dagli
       script di installazione di GovPay.
   * - API Pendenze di GovPay (core)
     - sì, per i pagamenti spontanei
     - Crea le pendenze di pagamento spontaneo, con le credenziali di
       un'applicazione GovPay autorizzata sugli Enti e sui tipi pendenza del
       portale.
   * - govpay-stampe-api (:ref:`componenti_stampe`)
     - sì, per i PDF
     - Produce i PDF di avvisi e ricevute.
   * - govpay-gde-api
     - no
     - Riceve gli eventi delle operazioni del portale, se il connettore del
       Giornale degli Eventi è abilitato in GovPay (:ref:`componenti_gde`).
       Un GDE non raggiungibile non blocca il servizio.
   * - Reverse proxy con autenticazione SPID/CIE
     - sì, per le funzioni riservate
     - Autentica l'utente e inoltra gli header ``X-SPID-*``; senza, sono
       disponibili solo le operazioni pubbliche.
   * - govpay-portal
     - no
     - Frontend del portale dei pagamenti, client di queste API.

In GovPay si configurano anche la protezione delle API pubbliche (reCAPTCHA),
la definizione dei form di pagamento spontaneo dei tipi pendenza e i livelli
di log, che il servizio rilegge dal database senza riavvio.

.. code-block:: text

    Browser ── govpay-portal (frontend)
                     │
             reverse proxy SPID/CIE  ── header X-SPID-*
                     │
            ┌────────▼──────────┐
            │ govpay-portal-api │
            └──┬─────┬──────┬───┘
               │     │      │
     database  │     │      │ PDF avvisi e ricevute
     GovPay ◄──┘     │      └──► govpay-stampe-api
        (letture)    │
                     ├──► API Pendenze di GovPay (creazione pendenze)
                     └──► govpay-gde-api (eventi, asincrono)

.. toctree::
   :caption: Argomenti trattati:
   :maxdepth: 2

   dispiegamento
   configurazione
   docker
   utilizzo
