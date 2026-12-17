.. _componenti_stampe_esempi:

Esempi di stampa
================

Gli esempi usano un servizio in ascolto su ``http://localhost:10003`` (jar o
container); con il war la base è ``http://<host>:<porta>/govpay-stampe-api``. Il
servizio espone anche la specifica e la Swagger UI su ``/v3/api-docs`` e
``/swagger-ui/index.html``. I dati negli esempi sono fittizi.

Di norma i PDF sono chiesti dai componenti GovPay; le chiamate dirette servono
per verificare il servizio, per provare l'aspetto di un avviso o per integrare
un nuovo componente.

Tutte le operazioni sono ``POST`` con corpo JSON
(``Content-Type: application/json``) e rispondono ``201`` con il PDF. Con
``curl`` il PDF si salva con ``-o <file>``, oppure con ``-OJ`` usando il nome
proposto dal servizio nell'header ``Content-Disposition``.

Loghi
-----

I campi dei loghi (``first_logo`` e ``second_logo`` negli avvisi,
``creditor_logo`` e ``pagopa_logo`` nelle ricevute) contengono i byte
dell'immagine codificati in base64: PNG, JPEG, GIF, SVG, BMP o TIFF. Il tipo
dell'immagine è riconosciuto dal contenuto.

Negli esempi il logo è un PNG di un solo pixel, perché le richieste siano
eseguibili così come sono. Per usare il logo vero dell'ente si inserisce la sua
codifica base64 nel file JSON, per esempio con ``jq``:

.. code-block:: bash

   jq --arg logo "$(base64 -w0 logo-ente.png)" '.first_logo = $logo' \
      avviso.json > avviso-con-logo.json

Un logo che non si può stampare non blocca il documento, che viene prodotto
senza quel logo (:ref:`componenti_stampe_configurazione`). Gli SVG che fanno
riferimento a risorse esterne (immagini remote, ``@import`` CSS) non sono
caricati, per sicurezza; un SVG con un'immagine PNG o JPEG incorporata come URI
data si stampa. Per compatibilità, nei loghi dell'avviso è accettata anche la
codifica base64 della URI data (``data:image/png;base64,...``).

Avviso di pagamento
-------------------

``POST /standard`` genera un avviso di pagamento. Esempio con rata unica, senza
bollettino postale:

.. code-block:: bash

   curl -sS -X POST http://localhost:10003/standard \
     -H 'Content-Type: application/json' \
     --data @avviso.json \
     -o avviso.pdf

con ``avviso.json``:

.. code-block:: json

   {
     "language": "it",
     "first_logo": "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==",
     "title": "TARI 2026 - Tassa sui rifiuti",
     "creditor": {
       "fiscal_code": "01234567890",
       "business_name": "Comune di Esempio",
       "department_name": "Ufficio Tributi",
       "info_line_1": "Tel 000 0000000",
       "info_line_2": "tributi@comune.esempio.it",
       "cbill_code": "ABCDE"
     },
     "debtor": {
       "fiscal_code": "RSSMRA80A01H501U",
       "full_name": "Mario Rossi",
       "address_line_1": "Via Roma, 1",
       "address_line_2": "00100 Roma (RM)"
     },
     "postal": false,
     "full": {
       "amount": 150.00,
       "due_date": "2026-12-31",
       "notice_number": "301000000000012345",
       "qrcode": "PAGOPA|002|301000000000012345|01234567890|15000"
     }
   }

Il servizio risponde ``201`` con il PDF; il nome proposto è
``<codice fiscale dell'ente>_<numero avviso>.pdf``:

.. code-block:: http

   HTTP/1.1 201
   X-Transaction-ID: 3d65baf9-1135-4c60-9af7-d4e83b184e37
   X-Correlation-ID: 8f37a6ed-eb44-47c7-9612-ed2fbc960b5c
   Content-Disposition: attachment; filename="01234567890_301000000000012345.pdf"
   Content-Type: application/pdf
   Content-Length: 37787

.. code-block:: bash

   $ file avviso.pdf
   avviso.pdf: PDF document, version 1.4, 1 page(s)

Campi principali dell'avviso:

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Campi
     - Contenuto
   * - ``language``
     - Lingua dell'avviso, obbligatoria: ``it``, ``en``, ``de``, ``fr``,
       ``sl``. L'avviso monolingue è sempre stampato in italiano; la lingua
       conta negli avvisi bilingue.
   * - ``title``
     - Causale dell'avviso, obbligatoria.
   * - ``first_logo``, ``second_logo``
     - Logo dell'ente, obbligatorio, e secondo logo facoltativo.
   * - ``creditor``
     - Ente creditore: ``fiscal_code`` e ``business_name`` obbligatori;
       ``department_name``, ``info_line_1``, ``info_line_2`` (recapiti),
       ``cbill_code`` (codice CBILL, 5 caratteri), ``postal_auth_message``,
       ``pay_on_website``.
   * - ``debtor``
     - Debitore: ``fiscal_code`` e ``full_name`` obbligatori, indirizzo in
       ``address_line_1`` e ``address_line_2``.
   * - ``postal``
     - Obbligatorio: ``true`` aggiunge il bollettino postale.
   * - ``full``
     - Rata unica: ``amount``, ``notice_number`` (18 cifre) e ``qrcode``
       obbligatori, ``due_date`` e ``iban`` facoltativi.
   * - ``instalments``
     - Rate, con gli stessi campi di ``full`` più ``instalment_number``.
   * - ``reduced_payments``
     - Pagamenti in forma ridotta, con gli stessi campi di ``full`` più
       ``threshold_type`` e ``threshold_days``.
   * - ``informativa_importo``
     - Testo che sostituisce la nota standard sull'importo; con stringa vuota
       la nota è omessa.
   * - ``second_language``
     - Seconda lingua dell'avviso bilingue.

Va indicata almeno una tra rata unica, rate e pagamenti in forma ridotta; rate
e pagamenti in forma ridotta non si possono indicare insieme. Altrimenti il
servizio risponde ``422``.

Il campo ``qrcode`` è il contenuto del codice QR pagoPA
(``PAGOPA|002|<numero avviso>|<codice fiscale ente>|<importo in centesimi>``):
il servizio lo codifica nel codice QR così come lo riceve.

Avviso con rate
~~~~~~~~~~~~~~~

Le rate si indicano nella lista ``instalments``, con il numero di ciascuna in
``instalment_number``. Al posto di ``full`` dell'esempio precedente:

.. code-block:: json

   "instalments": [
     {
       "amount": 75.00,
       "due_date": "2026-06-30",
       "notice_number": "301000000000012346",
       "qrcode": "PAGOPA|002|301000000000012346|01234567890|7500",
       "instalment_number": 1
     },
     {
       "amount": 75.00,
       "due_date": "2026-09-30",
       "notice_number": "301000000000012347",
       "qrcode": "PAGOPA|002|301000000000012347|01234567890|7500",
       "instalment_number": 2
     }
   ]

Con ``full`` e ``instalments`` insieme l'avviso riporta sia la rata unica sia
il piano rateale. Con molte rate l'avviso prosegue su più pagine.

Pagamenti in forma ridotta
~~~~~~~~~~~~~~~~~~~~~~~~~~

``reduced_payments`` contiene importi legati a una soglia temporale:
``threshold_type`` ``ENTRO`` o ``OLTRE`` e ``threshold_days``, il numero di
giorni. Al posto di ``full``:

.. code-block:: json

   "reduced_payments": [
     {
       "amount": 120.00,
       "due_date": "2026-12-31",
       "notice_number": "301000000000030001",
       "qrcode": "PAGOPA|002|301000000000030001|01234567890|12000",
       "threshold_type": "ENTRO",
       "threshold_days": 60
     },
     {
       "amount": 150.00,
       "due_date": "2027-03-31",
       "notice_number": "301000000000030002",
       "qrcode": "PAGOPA|002|301000000000030002|01234567890|15000",
       "threshold_type": "OLTRE",
       "threshold_days": 60
     }
   ]

Avviso bilingue
~~~~~~~~~~~~~~~

Con ``second_language`` l'avviso è bilingue: italiano in nero e traduzione in
grigio, secondo il modello "Avviso con seconda lingua" della specifica pagoPA.
Si indica la seconda lingua (``de``, ``sl``, ``en`` o ``fr``) e la causale
tradotta; il campo ``bilinguism`` è obbligatorio ma non è considerato: con
``second_language`` l'avviso è sempre bilingue. Da aggiungere all'esempio
iniziale:

.. code-block:: json

   "second_language": {
     "language": "de",
     "title": "Müllgebühr 2026",
     "bilinguism": true
   }

Se ``informativa_importo`` è valorizzato, la sua traduzione va in
``second_language.informativa_importo``; senza ``informativa_importo`` la
traduzione è ignorata e restano le note standard in entrambe le lingue.

Nella sezione "Dove pagare" i canali digitali seguono la variante della
specifica pagoPA prevista per la seconda lingua: "Paga online" con il tedesco,
"Paga con l'app IO" con le altre lingue.

Secondo logo
~~~~~~~~~~~~

``second_logo``, con la stessa codifica di ``first_logo``, aggiunge un secondo
logo nell'intestazione, per esempio quello di un ente associato:

.. code-block:: json

   "second_logo": "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="

Avviso con bollettino postale
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Con ``postal: true`` l'avviso contiene il bollettino postale. Servono:

- ``creditor.postal_auth_message``: l'autorizzazione alla stampa in proprio dei
  bollettini;
- ``iban`` in ogni importo (``full``, ``instalments[]``,
  ``reduced_payments[]``): ``iban_code`` obbligatorio, il conto postale di
  accredito; ``owner_business_name``, l'intestatario se diverso da
  ``creditor.business_name``; ``postal_auth_message``, se diverso da quello
  dell'ente.

Rispetto all'esempio iniziale:

.. code-block:: json

   "creditor": {
     "fiscal_code": "01234567890",
     "business_name": "Comune di Esempio",
     "cbill_code": "ABCDE",
     "postal_auth_message": "Autorizzazione n. 0000 del 01/01/2026"
   },
   "postal": true,
   "full": {
     "amount": 150.00,
     "due_date": "2026-12-31",
     "notice_number": "301000000000012345",
     "qrcode": "PAGOPA|002|301000000000012345|01234567890|15000",
     "iban": { "iban_code": "IT60X0760103200000000123456" }
   }

Senza ``iban`` il servizio risponde ``422`` (``Iban obbligatorio in caso di
avviso postale``). Negli avvisi postali su più pagine tutti gli IBAN devono
avere lo stesso intestatario, perché l'intestatario del bollettino è unico per
il documento.

Altre opzioni
~~~~~~~~~~~~~

- ``creditor.pay_on_website``: con ``true`` la sezione "Dove pagare" riporta
  "oppure sul sito di <ente>, ..." invece di "oppure dal tuo Home Banking, ...";
  da usare quando l'ente ha un proprio portale di pagamento.
- ``informativa_importo``: sostituisce la nota standard sull'importo; con
  ``""`` la nota è omessa.

Violazione del Codice della Strada
----------------------------------

``POST /cds_violation`` genera l'avviso di una violazione del Codice della
Strada, con due importi: scontato (``discounted_amount``) e ridotto
(``reduced_amount``). Gli altri campi sono quelli dell'avviso di pagamento,
compreso il bollettino postale.

.. code-block:: bash

   curl -sS -X POST http://localhost:10003/cds_violation \
     -H 'Content-Type: application/json' \
     --data @violazione.json \
     -o violazione.pdf

con ``violazione.json``:

.. code-block:: json

   {
     "language": "it",
     "first_logo": "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==",
     "title": "Verbale n. 123/2026 - Violazione art. 7 CdS",
     "creditor": {
       "fiscal_code": "01234567890",
       "business_name": "Comune di Esempio",
       "department_name": "Polizia Locale",
       "cbill_code": "ABCDE"
     },
     "debtor": {
       "fiscal_code": "RSSMRA80A01H501U",
       "full_name": "Mario Rossi",
       "address_line_1": "Via Roma, 1",
       "address_line_2": "00100 Roma (RM)"
     },
     "postal": false,
     "discounted_amount": {
       "amount": 29.40,
       "due_date": "2026-12-22",
       "notice_number": "301000000000020001",
       "qrcode": "PAGOPA|002|301000000000020001|01234567890|2940"
     },
     "reduced_amount": {
       "amount": 42.00,
       "due_date": "2027-02-15",
       "notice_number": "301000000000020002",
       "qrcode": "PAGOPA|002|301000000000020002|01234567890|4200"
     }
   }

Il nome proposto per il PDF usa il numero avviso dell'importo scontato.

Con ``second_language`` l'avviso è bilingue, solo italiano e tedesco:
``language`` deve essere ``it`` e ``second_language.language`` ``de``:

.. code-block:: json

   "second_language": {
     "language": "de",
     "title": "Protokoll Nr. 123/2026 - Verstoß Art. 7 StVO",
     "bilinguism": true
   }

Il bilingue non è disponibile con il bollettino postale e la causale, in
ciascuna lingua, non può superare 110 caratteri; negli altri casi il servizio
risponde ``422``.

Ricevuta di pagamento
---------------------

``POST /receipt`` genera la ricevuta di un pagamento pagoPA:

.. code-block:: bash

   curl -sS -X POST http://localhost:10003/receipt \
     -H 'Content-Type: application/json' \
     -H 'X-Correlation-ID: esempio-ricevuta-001' \
     --data @ricevuta.json \
     -OJ

con ``ricevuta.json``:

.. code-block:: json

   {
     "creditor_logo": "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==",
     "pagopa_logo": "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==",
     "organization": {
       "fiscal_code": "01234567890",
       "business_name": "Comune di Esempio",
       "address": "Piazza del Municipio, 1",
       "location": "00100 Roma (RM)"
     },
     "payer": {
       "fiscal_code": "RSSMRA80A01H501U",
       "full_name": "Mario Rossi",
       "address": "Via Roma, 1",
       "location": "00100 Roma (RM)"
     },
     "payment_subject": "TARI 2026 - Tassa sui rifiuti",
     "psp": "Banca di Esempio S.p.A.",
     "amount": 150.00,
     "operation_date": "15/12/2026 10:30:00",
     "application_date": "15/12/2026",
     "status": "EXECUTED",
     "creditor_reference_id": "01000000000012345",
     "receipt_id": "a1b2c3d4e5f60718293a4b5c6d7e8f90",
     "object_version": "SANP_240_V2",
     "items": [
       {
         "description": "TARI 2026 - Quota fissa",
         "iur": "IUR20261215001",
         "amount": 100.00,
         "status": "EXECUTED"
       },
       {
         "description": "TARI 2026 - Quota variabile",
         "iur": "IUR20261215002",
         "amount": 50.00,
         "status": "EXECUTED"
       }
     ]
   }

Con ``-OJ`` il PDF è salvato con il nome proposto dal servizio,
``<codice fiscale dell'ente>_<IUV>_ricevuta.pdf``, qui
``01234567890_01000000000012345_ricevuta.pdf``. Il correlation id inviato è
restituito nell'header ``X-Correlation-ID`` della risposta.

Tutti i campi sono obbligatori:

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Campi
     - Contenuto
   * - ``creditor_logo``, ``pagopa_logo``
     - Logo dell'ente e logo di pagoPA (vedi `Loghi`_).
   * - ``organization``
     - Ente creditore: ``fiscal_code``, ``business_name``, ``address``,
       ``location``.
   * - ``payer``
     - Soggetto pagatore: ``fiscal_code``, ``full_name``, ``address``,
       ``location``.
   * - ``payment_subject``, ``psp``, ``amount``
     - Causale, PSP che ha eseguito il pagamento, importo totale.
   * - ``operation_date``, ``application_date``
     - Data e ora dell'operazione e data di applicazione, come testo da
       stampare.
   * - ``status``
     - Esito: ``EXECUTED``, ``NOT_EXECUTED``, ``PARTIALLY_EXECUTED``,
       ``EXPIRED`` (decorrenza termini), ``PARTIALLY_EXPIRED``.
   * - ``creditor_reference_id``, ``receipt_id``
     - IUV e codice contesto pagamento (CCP).
   * - ``object_version``
     - Versione del tracciato pagoPA: ``SANP_240_V2``, ``SANP_240``,
       ``SANP_230``.
   * - ``items``
     - Voci del pagamento, almeno una: ``description``, ``iur``, ``amount``,
       ``status`` (``EXECUTED`` o ``NOT_EXECUTED``).

Errori
------

Gli errori sono in formato ``application/problem+json``; ``detail`` indica il
campo o la regola violata. Un numero avviso di lunghezza errata:

.. code-block:: json

   {
     "detail": "Field error in object 'paymentNotice' on field 'full.noticeNumber': rejected value [123]; must match \"[0-9]{18}\"",
     "instance": null,
     "status": 400,
     "title": "Bad Request",
     "type": "https://www.rfc-editor.org/rfc/rfc9110.html#name-400-bad-request"
   }

Un avviso postale senza IBAN:

.. code-block:: json

   {
     "detail": "Iban obbligatorio in caso di avviso postale",
     "instance": null,
     "status": 422,
     "title": "Unprocessable Entity",
     "type": "https://www.rfc-editor.org/rfc/rfc9110.html#name-422-unprocessable-content"
   }

Gli stati di errore possibili sono elencati in :ref:`componenti_stampe`.
