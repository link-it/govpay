.. _componenti_gde_eventi:

Salvataggio e lettura degli eventi
==================================

Gli esempi usano un GDE in ascolto su ``http://localhost:10002`` (jar o
container); con il war la base è ``http://<host>:<porta>/govpay-gde-api``. Il
servizio espone anche la specifica e la Swagger UI su ``/v3/api-docs`` e
``/swagger-ui/index.html``. I dati negli esempi sono fittizi.

Di norma gli eventi sono scritti dai componenti GovPay e letti dalla console;
le chiamate dirette servono per integrare un nuovo componente, per verifiche o
per estrarre gli eventi verso altri strumenti.

Struttura di un evento
----------------------

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Campi
     - Contenuto
   * - ``componente``, ``categoriaEvento``, ``ruolo``
     - Chi registra l'evento: per esempio ``API_PAGOPA``, ``INTERFACCIA``
       (chiamata verso un sistema esterno) e ``CLIENT`` (il componente è chi
       chiama). Valori ammessi nella specifica.
   * - ``tipoEvento``, ``sottotipoEvento``
     - L'operazione, per esempio ``getOrganizationReceiptIuvIur``.
   * - ``esito``, ``sottotipoEsito``, ``dettaglioEsito``, ``severita``
     - Esito ``OK``, ``KO`` o ``FAIL``, con il codice e il messaggio dell'errore.
   * - ``dataEvento``, ``durataEvento``
     - Inizio dell'operazione e durata in millisecondi.
   * - ``idDominio``, ``iuv``, ``ccp``, ``idA2A``, ``idPendenza``, ``codDocumento``, ``idPagamento``
     - Riferimenti al pagamento e alla pendenza, usati per le ricerche.
   * - ``datiPagoPA``
     - Identificativi pagoPA: PSP, canale, stazione, flusso, ...
   * - ``parametriRichiesta``, ``parametriRisposta``
     - URL, metodo, header, stato HTTP e messaggi; i ``payload`` sono in
       Base64.
   * - ``clusterId``, ``transactionId``
     - Nodo e transazione del componente che ha registrato l'evento.

Salvataggio
-----------

``POST /eventi`` registra un evento. Esempio di una lettura di ricevuta da
pagoPA:

.. code-block:: bash

   curl -i -X POST http://localhost:10002/eventi \
     -H 'Content-Type: application/json' \
     -H 'X-Correlation-ID: esempio-doc-001' \
     --data @evento.json

con ``evento.json``:

.. code-block:: json

   {
     "componente": "API_PAGOPA",
     "categoriaEvento": "INTERFACCIA",
     "ruolo": "CLIENT",
     "tipoEvento": "getOrganizationReceiptIuvIur",
     "esito": "OK",
     "dataEvento": "2026-12-16T10:15:30.120+01:00",
     "durataEvento": 245,
     "idDominio": "01234567890",
     "iuv": "01000000000012345",
     "ccp": "rcp-0001",
     "idA2A": "GESTIONALE",
     "idPendenza": "PEND-2026-0001",
     "datiPagoPA": {
       "idDominio": "01234567890",
       "idIntermediario": "01234567890",
       "idStazione": "01234567890_01"
     },
     "parametriRichiesta": {
       "dataOraRichiesta": "2026-12-16T10:15:30.120+01:00",
       "url": "https://api.platform.pagopa.it/receipts/v1/organizations/01234567890/receipts/rcp-0001/paymentoptions/01000000000012345",
       "method": "GET",
       "headers": [ { "nome": "Accept", "valore": "application/json" } ]
     },
     "parametriRisposta": {
       "dataOraRisposta": "2026-12-16T10:15:30.365+01:00",
       "status": 200,
       "headers": [ { "nome": "Content-Type", "valore": "application/json" } ],
       "payload": "eyJyZWNlaXB0SWQiOiJyY3AtMDAwMSIsImRlYnRvciI6eyJlbnRpdHlUeXBlIjoiRiIsImZ1bGxOYW1lIjoiTWFyaW8gUm9zc2kifX0="
     },
     "clusterId": "NODO_1",
     "transactionId": "3f1c2a4e-7b8d-4e2f-9a10-5c6d7e8f9a0b"
   }

Il servizio risponde ``201`` senza corpo; l'header ``Location`` contiene la URL
dell'evento creato e il correlation id ricevuto viene restituito:

.. code-block:: http

   HTTP/1.1 201
   X-Transaction-ID: d05417d2-ee16-480d-a07d-5af490a65a4e
   X-Correlation-ID: esempio-doc-001
   Location: http://localhost:10002/eventi/2

Un evento di errore riporta l'esito ``KO`` con codice e messaggio:

.. code-block:: json

   {
     "esito": "KO",
     "sottotipoEsito": "404",
     "dettaglioEsito": "Ricevuta non trovata su pagoPA",
     "parametriRisposta": { "status": 404 }
   }

(gli altri campi come nell'esempio precedente).

Lettura di un evento
--------------------

``GET /eventi/{id}`` restituisce l'evento completo, con i messaggi:

.. code-block:: bash

   curl http://localhost:10002/eventi/2

.. code-block:: json

   {
     "id": 2,
     "componente": "API_PAGOPA",
     "categoriaEvento": "INTERFACCIA",
     "ruolo": "CLIENT",
     "tipoEvento": "getOrganizationReceiptIuvIur",
     "esito": "OK",
     "dataEvento": "2026-12-16T10:15:30.120+01:00",
     "durataEvento": 245,
     "idDominio": "01234567890",
     "iuv": "01000000000012345",
     "ccp": "rcp-0001",
     "parametriRisposta": {
       "dataOraRisposta": "2026-12-16T10:15:30.365+01:00",
       "status": 200,
       "payload": "eyJyZWNlaXB0SWQiOiJyY3AtMDAwMSIsImRlYnRvciI6eyJlbnRpdHlUeXBlIjoiRiIsImZ1bGxOYW1lIjoiTWFyaW8gUm9zc2kifX0="
     },
     "_links": {}
   }

La risposta, qui accorciata, contiene tutti i campi dell'evento, anche quelli
non valorizzati (``null``). Per leggere un messaggio:

.. code-block:: bash

   curl -s http://localhost:10002/eventi/2 | jq -r '.parametriRisposta.payload' | base64 -d

Ricerca
-------

``GET /eventi`` restituisce gli eventi che soddisfano tutti i filtri indicati,
dal più recente, con i messaggi:

.. code-block:: bash

   # eventi di un pagamento
   curl 'http://localhost:10002/eventi?idDominio=01234567890&iuv=01000000000012345'

   # errori di un componente in una finestra temporale, con il totale
   curl -G http://localhost:10002/eventi \
     --data-urlencode 'dataDa=2026-12-16T10:00:00+01:00' \
     --data-urlencode 'dataA=2026-12-16T11:00:00+01:00' \
     --data-urlencode 'componente=API_PAGOPA' \
     --data-urlencode 'esito=KO' \
     --data-urlencode 'total=true'

   # ricerca nel testo dell'esito (sottotipoEsito e dettaglioEsito, senza distinzione di maiuscole)
   curl -G http://localhost:10002/eventi --data-urlencode 'messaggi=non trovata'

Filtri disponibili:

.. list-table::
   :header-rows: 1
   :widths: 35 65

   * - Parametro
     - Filtro
   * - ``dataDa``, ``dataA``
     - Finestra temporale su ``dataEvento``; data e ora con fuso orario,
       da codificare nella URL (``+`` → ``%2B``).
   * - ``idDominio``
     - Dominio beneficiario; ripetibile per più domini
       (``?idDominio=A&idDominio=B``).
   * - ``iuv``, ``ccp``, ``idA2A``, ``idPendenza``, ``codDocumento``
     - Riferimenti al pagamento e alla pendenza.
   * - ``componente``, ``categoriaEvento``, ``ruolo``, ``tipoEvento``, ``sottotipoEvento``
     - Origine e tipo dell'evento.
   * - ``esito``, ``severitaDa``, ``severitaA``
     - Esito e intervallo di severità.
   * - ``messaggi``
     - Testo contenuto in ``sottotipoEsito`` o ``dettaglioEsito``.

La risposta contiene le informazioni di pagina e gli eventi:

.. code-block:: json

   {
     "page": { "offset": 0, "limit": 25, "hasNext": false, "total": 1 },
     "items": [
       { "id": 4, "esito": "KO", "iuv": "01000000000012343", "...": "..." }
     ]
   }

``total`` è calcolato solo con ``total=true``, perché su tabelle grandi è
un'operazione costosa; altrimenti vale ``null`` e ``hasNext`` indica se ci sono
altri risultati.

Paginazione
-----------

``limit`` fissa il numero di eventi per pagina, da 1 a 100 (default 25). Sono
disponibili due modalità:

- **OFFSET** (default): ``offset`` indica quanti eventi saltare. Semplice, ma
  il costo cresce con la profondità della pagina.

  .. code-block:: bash

     curl 'http://localhost:10002/eventi?idDominio=01234567890&limit=2&offset=2'

- **CURSOR**: per scorrere molti eventi, con costo costante. La prima pagina si
  chiede con ``pagingMode=CURSOR``; le successive passando ``cursorData`` e
  ``cursorId``, cioè ``dataEvento`` e ``id`` dell'ultimo evento della pagina
  precedente, finché ``hasNext`` è ``true``. ``offset`` è ignorato.

  .. code-block:: bash

     # prima pagina
     curl 'http://localhost:10002/eventi?idDominio=01234567890&pagingMode=CURSOR&limit=2'

     # pagina successiva: dataEvento e id dell'ultimo evento ricevuto
     curl -G http://localhost:10002/eventi \
       --data-urlencode 'idDominio=01234567890' \
       --data-urlencode 'pagingMode=CURSOR' \
       --data-urlencode 'limit=2' \
       --data-urlencode 'cursorData=2026-12-16T10:22:00.000+01:00' \
       --data-urlencode 'cursorId=3'

Consultazione dalla console
---------------------------

Gli eventi salvati dal GDE si trovano nella stessa tabella degli eventi del
core e compaiono quindi nel Giornale degli Eventi della console
(:ref:`utente_giornale`), con gli stessi filtri per dominio, IUV, pendenza ed
esito.
