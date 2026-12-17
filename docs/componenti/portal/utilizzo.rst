.. _componenti_portal_utilizzo:

Utilizzo delle API
==================

Gli esempi usano il servizio in ascolto su ``http://localhost:8080`` (jar o
container); con il war la base è ``http://<host>:<porta>/govpay-portal-api``,
dietro al reverse proxy quella pubblicata dal proxy. Il servizio espone anche
la specifica generata su ``/api-docs`` e la Swagger UI su
``/swagger-ui.html``. I dati negli esempi sono fittizi.

Di norma le API sono chiamate dal frontend del portale attraverso il reverse
proxy; le chiamate dirette servono per integrare un altro frontend o per
verificare la configurazione.

Autenticazione
--------------

Il servizio riconosce l'utente dagli header inoltrati dal reverse proxy dopo
il login SPID o CIE (:ref:`componenti_portal_configurazione`):

.. list-table::
   :header-rows: 1
   :widths: 35 65

   * - Header
     - Contenuto
   * - ``X-SPID-FISCALNUMBER``
     - Codice fiscale dell'utente, anche con il prefisso ``TINIT-``. Se
       valorizzato, la richiesta è autenticata.
   * - ``X-SPID-NAME``, ``X-SPID-FAMILYNAME``
     - Nome e cognome.
   * - ``X-SPID-EMAIL``, ``X-SPID-MOBILEPHONE``, ``X-SPID-ADDRESS``
     - Email, cellulare e indirizzo, restituiti nel profilo.

Negli esempi gli header sono impostati direttamente, al posto del proxy: si
fanno sulla rete interna, raggiungendo il servizio senza passare dal proxy.
Le richieste senza header sono anonime e accedono solo alle operazioni
pubbliche.

Le richieste ``POST`` richiedono il token CSRF: il servizio lo restituisce nel
cookie ``XSRF-TOKEN`` a ogni risposta, e va rimandato nell'header
``X-XSRF-TOKEN`` insieme al cookie. Con curl si conservano i cookie in un file:

.. code-block:: bash

   curl -s -c cookie.txt -o /dev/null http://localhost:8080/domini
   XSRF=$(awk '$6 == "XSRF-TOKEN" {print $7}' cookie.txt)

Login, profilo e logout
-----------------------

.. code-block:: bash

   curl -s -b cookie.txt -c cookie.txt http://localhost:8080/login \
     -H 'X-SPID-FISCALNUMBER: TINIT-RSSMRA80A01H501U' \
     -H 'X-SPID-NAME: Mario' \
     -H 'X-SPID-FAMILYNAME: Rossi' \
     -H 'X-SPID-EMAIL: mario.rossi@example.org'

.. code-block:: json

   {
     "nome": "RSSMRA80A01H501U",
     "anagrafica": {
       "tipo": "F",
       "identificativo": "RSSMRA80A01H501U",
       "anagrafica": "Mario Rossi",
       "email": "mario.rossi@example.org"
     }
   }

``GET /profilo`` restituisce lo stesso profilo, ``GET /logout`` chiude la
sessione. Le varianti ``GET /login/{urlID}`` e ``GET /logout/{urlID}``
rispondono ``303`` con la URL configurata per ``urlID`` nell'header
``Location``:

.. code-block:: bash

   curl -s -i http://localhost:8080/login/portale?lang=it \
     -H 'X-SPID-FISCALNUMBER: TINIT-RSSMRA80A01H501U'

Senza l'header del codice fiscale le operazioni autenticate rispondono
``403``.

Enti e tipi pendenza
--------------------

Le anagrafiche sono pubbliche:

.. code-block:: bash

   curl -s http://localhost:8080/domini
   curl -s http://localhost:8080/domini/01234567890
   curl -s -o logo.png http://localhost:8080/domini/01234567890/logo
   curl -s http://localhost:8080/domini/01234567890/tipiPendenza

Risposta di ``GET /domini/01234567890/tipiPendenza``:

.. code-block:: json

   {
     "risultati": [
       {
         "idTipoPendenza": "DIRITTI_SEGRETERIA",
         "descrizione": "Diritti di segreteria"
       }
     ]
   }

L'elenco comprende i tipi pendenza abilitati per l'Ente, con il pagamento
spontaneo abilitato e un form definito. Ogni elemento, come il dettaglio,
riporta anche il form, nel formalismo indicato da ``tipo``, e l'impaginazione
della pagina (qui omessi). Dettaglio:

.. code-block:: bash

   curl -s http://localhost:8080/domini/01234567890/tipiPendenza/DIRITTI_SEGRETERIA

.. code-block:: json

   {
     "idTipoPendenza": "DIRITTI_SEGRETERIA",
     "descrizione": "Diritti di segreteria",
     "form": {
       "tipo": "<tipo layout configurato in GovPay>",
       "definizione": { "...": "definizione del form configurata in GovPay" },
       "impaginazione": { "...": "testi e immagini della pagina" }
     }
   }

Il logo è restituito con il suo tipo MIME e con ``Cache-Control: public,
max-age=...``.

Pendenze del debitore
---------------------

``GET /pendenze/{idDominio}`` restituisce le pendenze dell'Ente delle opzioni
di pagamento di cui l'utente autenticato è debitore, dalla più recente; il
parametro ``stato`` filtra per stato: ``ESEGUITA``, ``NON_ESEGUITA``,
``ESEGUITA_PARZIALE``, ``ANNULLATA``, ``SCADUTA`` (non pagate con data di
scadenza passata), ``ANOMALA``.

.. code-block:: bash

   curl -s 'http://localhost:8080/pendenze/01234567890?stato=NON_ESEGUITA' \
     -H 'X-SPID-FISCALNUMBER: TINIT-RSSMRA80A01H501U'

Il dettaglio di una pendenza, con le voci e i dati di pagamento, risponde
``404`` se la pendenza non esiste o se il debitore non è l'utente:

.. code-block:: bash

   curl -s http://localhost:8080/pendenze/01234567890/301000000000012345 \
     -H 'X-SPID-FISCALNUMBER: TINIT-RSSMRA80A01H501U'

Le pendenze sono lette con il modello v3 di GovPay, in cui una pendenza
appartiene a un'opzione di pagamento di un debitore della posizione
debitoria. Regole valide per tutte le operazioni:

- elenco e dettaglio mostrano all'utente solo le pendenze delle opzioni di cui
  è debitore, anche quando la posizione debitoria ha più debitori; il codice
  fiscale è confrontato senza distinguere maiuscole e minuscole;
- una pendenza senza opzione di pagamento non è restituita da nessuna
  operazione (elenco, dettaglio, avviso, ricevuta), che risponde ``404``;
- una posizione debitoria con data di pubblicazione futura non è visibile fino
  a quel giorno, in ``Europe/Rome``; senza data di pubblicazione è visibile
  subito;
- lo stato ``ESEGUITA`` comprende i pagamenti eseguiti, incassati, eseguiti su
  altro canale ed eseguiti senza RPT, nel dettaglio, nel filtro dell'elenco e
  nello stato dell'avviso;
- le date sono restituite nel fuso ``Europe/Rome``.

Pagamento spontaneo
-------------------

``POST /pendenze/{idDominio}/{idTipoPendenza}`` riceve i dati del form del
tipo pendenza, li trasforma con il template configurato in GovPay e crea la
pendenza con l'API Pendenze (:ref:`componenti_portal_configurazione`). Il
body dipende dal form; per esempio:

.. code-block:: bash

   curl -s -b cookie.txt -X POST \
     http://localhost:8080/pendenze/01234567890/DIRITTI_SEGRETERIA \
     -H 'Content-Type: application/json' \
     -H "X-XSRF-TOKEN: ${XSRF}" \
     -H 'X-SPID-FISCALNUMBER: TINIT-RSSMRA80A01H501U' \
     --data '{"codiceFiscale": "RSSMRA80A01H501U", "nome": "Mario", "cognome": "Rossi", "importo": 16.00}'

Risposta, con il numero avviso e l'``UUID`` della pendenza creata:

.. code-block:: json

   {
     "idA2A": "PORTALE",
     "idPendenza": "DS-2026-000123",
     "idTipoPendenza": "DIRITTI_SEGRETERIA",
     "stato": "NON_ESEGUITA",
     "importo": 16.00,
     "numeroAvviso": "301000000000012345",
     "UUID": "a1b2c3d4e5f6"
   }

Senza autenticazione, se la protezione delle API pubbliche è abilitata in
GovPay, la richiesta deve portare il token reCAPTCHA ottenuto dal frontend,
nel parametro o nell'header configurato:

.. code-block:: bash

   curl -s -b cookie.txt -X POST \
     'http://localhost:8080/pendenze/01234567890/DIRITTI_SEGRETERIA?gRecaptchaResponse=<token>' \
     -H 'Content-Type: application/json' \
     -H "X-XSRF-TOKEN: ${XSRF}" \
     --data @form.json

Senza token valido la risposta è ``403``. Il servizio non avvia il pagamento
su pagoPA: la pendenza creata si paga con il numero avviso sui canali pagoPA,
anche stampando l'avviso descritto sotto.

Avviso di pagamento
-------------------

``GET /pendenze/{idDominio}/{numeroAvviso}/avviso`` restituisce l'avviso in
JSON o in PDF secondo l'header ``Accept``, che è obbligatorio: senza, la
risposta è ``406``. Con ``Accept: */*`` è restituito il PDF.

.. code-block:: bash

   # dati dell'avviso, con QR code e codice a barre
   curl -s http://localhost:8080/pendenze/01234567890/301000000000012345/avviso \
     -H 'Accept: application/json' \
     -H 'X-SPID-FISCALNUMBER: TINIT-RSSMRA80A01H501U'

   # PDF, prodotto da govpay-stampe-api
   curl -s -o avviso.pdf http://localhost:8080/pendenze/01234567890/301000000000012345/avviso \
     -H 'Accept: application/pdf' \
     -H 'X-SPID-FISCALNUMBER: TINIT-RSSMRA80A01H501U'

Il parametro ``linguaSecondaria`` produce un avviso bilingue: ``de``, ``en``,
``fr`` o ``sl``. L'oggetto del pagamento nella seconda lingua è la causale
tradotta della pendenza, nella proprietà ``linguaSecondariaCausale``: se la
pendenza non ce l'ha, l'avviso PDF è stampato solo in italiano. La data entro
cui pagare è la data di scadenza dell'avviso della pendenza; l'indirizzo del
debitore è quello del debitore dell'opzione di pagamento.

Senza autenticazione, con la protezione delle API pubbliche abilitata,
l'avviso è restituito se la richiesta porta l'``UUID`` della pendenza, quello
ricevuto alla creazione, oppure un token reCAPTCHA valido:

.. code-block:: bash

   curl -s -o avviso.pdf \
     'http://localhost:8080/pendenze/01234567890/301000000000012345/avviso?UUID=a1b2c3d4e5f6&linguaSecondaria=en' \
     -H 'Accept: application/pdf'

Il link con l'``UUID`` permette di predisporre collegamenti diretti alla
pagina di pagamento di una pendenza.

Ricevuta di pagamento
---------------------

``GET /pendenze/{idDominio}/{numeroAvviso}/ricevuta`` restituisce la ricevuta
della pendenza pagata, letta dal database di GovPay, in JSON o in PDF; come per
l'avviso l'header ``Accept`` è obbligatorio.

.. code-block:: bash

   curl -s http://localhost:8080/pendenze/01234567890/301000000000012345/ricevuta \
     -H 'Accept: application/json'

   curl -s -o ricevuta.pdf http://localhost:8080/pendenze/01234567890/301000000000012345/ricevuta \
     -H 'Accept: application/pdf'

Il PDF è restituito con ``Content-Disposition: attachment;
filename="ricevuta_<numeroAvviso>.pdf"``; quello dell'avviso con
``avviso_<numeroAvviso>.pdf``. Se la pendenza non esiste la risposta è
``404``.

Errori
------

Gli errori sono restituiti in JSON:

.. code-block:: json

   {
     "categoria": "AUTORIZZAZIONE",
     "codice": "403",
     "descrizione": "Accesso negato",
     "dettaglio": "Autenticazione richiesta"
   }

.. list-table::
   :header-rows: 1
   :widths: 15 85

   * - Stato
     - Significato
   * - ``400``
     - Richiesta non valida, per esempio un valore non ammesso per ``stato``.
   * - ``403``
     - Autenticazione mancante, token CSRF o reCAPTCHA non valido, sessione
       non valida, operazione non consentita.
   * - ``404``
     - Ente, tipo pendenza, pendenza o ``urlID`` non trovati.
   * - ``406``
     - Header ``Accept`` mancante o diverso da JSON e PDF, per avviso e
       ricevuta.
   * - ``422``
     - Pendenza non valida, pagamento spontaneo non abilitato per il tipo
       pendenza o errore nella trasformazione.
   * - ``502``
     - Errore restituito dall'API Pendenze di GovPay durante la creazione
       della pendenza.
   * - ``503``
     - Errore interno.

Ogni risposta riporta il correlation id, letto dall'header
``X-Correlation-ID`` o ``X-Request-ID`` della richiesta o generato, con cui
ritrovare la richiesta nei log del servizio e nel Giornale degli Eventi.
