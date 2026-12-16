.. _componenti_gde:

=================================
Giornale degli Eventi (GDE)
=================================

**govpay-gde-api** è il servizio REST del Giornale degli Eventi: registra gli
eventi prodotti dai componenti esterni di GovPay e ne permette la
consultazione.

- **Repository:** https://github.com/link-it/govpay-gde-api
- **README:** `README di govpay-gde-api <https://github.com/link-it/govpay-gde-api/blob/3.11.x/README.md>`__
- **Release:** https://github.com/link-it/govpay-gde-api/releases
- **Immagine Docker:** `linkitaly/govpay-gde-api <https://hub.docker.com/r/linkitaly/govpay-gde-api>`_
- **Specifica delle API:** `openapi.yaml <https://github.com/link-it/govpay-gde-api/blob/3.11.x/src/main/resources/openapi.yaml>`__
- **Versione prevista dal rilascio:** indicata dalla variabile ``GDE_VERSION``
  del file ``.env`` dell'esempio descritto in :ref:`inst_container`.

Ruolo
-----

Per ogni operazione rilevante, il Giornale degli Eventi raccoglie un evento
con esito, durata, dati della richiesta e della risposta e riferimenti al
pagamento: dominio, IUV, pendenza, flusso di rendicontazione, tracciato. Gli
eventi sono salvati nella tabella ``eventi`` del database di GovPay, dove sono
consultabili dalla console di gestione insieme a quelli del core
(:ref:`govpay_console`).

Il servizio espone tre operazioni:

.. list-table::
   :header-rows: 1
   :widths: 20 25 55

   * - Operazione
     - Metodo e path
     - Descrizione
   * - ``addEvento``
     - ``POST /eventi``
     - Registra un nuovo evento.
   * - ``findEventi``
     - ``GET /eventi``
     - Ricerca paginata degli eventi, con filtri e ordinamento.
   * - ``getEventoById``
     - ``GET /eventi/{id}``
     - Dettaglio di un evento.

.. warning::

   Il servizio non applica autenticazione: va esposto solo sulla rete
   interna dei componenti GovPay.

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
     - Contiene la tabella ``eventi`` e la sequenza ``seq_eventi``, create
       dagli script di installazione di GovPay: il GDE non crea lo schema.
   * - Componenti che scrivono eventi
     - no
     - Inviano gli eventi con ``POST /eventi``: govpay-aca-batch,
       govpay-fdr-batch, govpay-iban-batch, govpay-maggioli-jppa,
       govpay-notify-batch, govpay-rt-batch, govpay-tracciati-batch,
       govpay-pendenze-api, govpay-portal-api.
   * - govpay-console-api
     - no
     - Legge gli eventi con ``GET /eventi`` per mostrarli nella nuova console
       di backoffice.
   * - GovPay (core)
     - no
     - Il connettore del servizio Giornale degli Eventi, nelle Impostazioni
       della console, indica la URL del GDE ai componenti che scrivono
       eventi (:ref:`inst_componenti_aggiuntivi`).

Chi scrive eventi deve poter raggiungere il GDE: nell'installazione su
container (:ref:`inst_container`) i batch partono solo dopo che il GDE
risponde all'health check.

.. toctree::
   :caption: Argomenti trattati:
   :maxdepth: 2

   dispiegamento
   configurazione
   docker
   eventi
