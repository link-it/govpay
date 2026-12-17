.. _componenti_stampe:

==============================
Stampa di avvisi e ricevute
==============================

**govpay-stampe-api** è il servizio REST che genera in PDF gli avvisi di
pagamento pagoPA e le ricevute di pagamento, a partire dai dati ricevuti nella
richiesta.

- **Repository:** https://github.com/link-it/govpay-stampe-api
- **README:** `README di govpay-stampe-api <https://github.com/link-it/govpay-stampe-api/blob/3.11.x/README.md>`__
- **Release:** https://github.com/link-it/govpay-stampe-api/releases
- **Immagine Docker:** `linkitaly/govpay-stampe-api <https://hub.docker.com/r/linkitaly/govpay-stampe-api>`_
- **Specifica delle API:** `govpay-stampe.yaml <https://github.com/link-it/govpay-stampe-api/blob/3.11.x/src/main/resources/govpay-stampe.yaml>`__
- **Versione:** per GovPay 3.11 serve la linea ``2.1`` del componente (ramo
  ``3.11.x``), che non ha ancora una release: fino alla prima release si usa
  l'immagine di sviluppo ``linkitaly/govpay-stampe-api-dev``
  (:ref:`componenti_stampe_docker`). Le release ``2.0.x`` sono della linea
  3.10. Nell'esempio descritto in :ref:`inst_container` la versione
  dell'immagine è nella variabile ``STAMPE_VERSION`` del file ``.env``.

Ruolo
-----

Il servizio riceve in JSON i dati di un avviso o di una ricevuta e restituisce
il PDF, prodotto con Apache FOP dai layout inclusi nel jar. Non ha base dati e
non conserva nulla: ogni richiesta è indipendente, e per questo il servizio si
può replicare liberamente su più istanze.

Il servizio espone tre operazioni:

.. list-table::
   :header-rows: 1
   :widths: 25 20 55

   * - Operazione
     - Metodo e path
     - Descrizione
   * - ``createPaymentNotice``
     - ``POST /standard``
     - Avviso di pagamento: rata unica, rate multiple, pagamenti in forma
       ridotta, con o senza bollettino postale, monolingue o bilingue.
   * - ``createCdsViolationNotice``
     - ``POST /cds_violation``
     - Avviso per violazione del Codice della Strada, con importo scontato e
       ridotto.
   * - ``createReceipt``
     - ``POST /receipt``
     - Ricevuta di pagamento pagoPA.

Le operazioni rispondono ``201`` con il PDF (``application/pdf``, nome del file
in ``Content-Disposition``) oppure con un errore in formato
``application/problem+json``:

.. list-table::
   :header-rows: 1
   :widths: 15 85

   * - Stato
     - Causa
   * - ``400``
     - Dati non validi: campo obbligatorio mancante, formato errato o valore
       non ammesso.
   * - ``404``
     - Path inesistente.
   * - ``405``
     - Metodo diverso da ``POST``.
   * - ``415``
     - ``Content-Type`` diverso da ``application/json``.
   * - ``422``
     - Dati formalmente validi ma incoerenti: per esempio avviso postale senza
       IBAN, rate e pagamenti in forma ridotta nella stessa richiesta, bilingue
       della violazione del Codice della Strada in una lingua diversa dal
       tedesco.
   * - ``503``
     - Errore interno nella generazione del PDF.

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
     - no
     - Non usato: il servizio non ha base dati e non richiede driver JDBC.
   * - govpay-portal-api (:ref:`componenti_portal`)
     - no
     - Chiama il servizio per i PDF di avvisi e ricevute del portale di
       pagamento (proprietà ``govpay.stampe.base-url``, nel container
       variabile ``GOVPAY_API_STAMPE_URL``).

I componenti che lo usano devono poterlo raggiungere: nell'installazione su
container (:ref:`inst_container`) il servizio ``govpay-stampe`` è sulla rete
interna del progetto e non pubblica porte verso l'esterno.

.. toctree::
   :caption: Argomenti trattati:
   :maxdepth: 2

   dispiegamento
   configurazione
   docker
   stampe
