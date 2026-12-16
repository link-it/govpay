.. _inst_monitoraggio:

Servizi di Monitoraggio
=======================

Per consentire l'integrazione con i sistemi di monitoraggio, GovPay
mette a disposizione servizi interrogabili per verificare il
funzionamento del sistema.

Sonda di liveness e readiness
-----------------------------

Per le sonde di liveness e readiness del core (healthcheck di Docker,
probe di Kubernetes, bilanciatori) si usa il servizio:

.. code-block:: text

   GET /govpay-api-backoffice/rs/basic/v1/info

Il servizio non richiede autenticazione e, quando il core è avviato,
risponde ``200`` con un messaggio di questo formato:

.. code-block:: json

   {
     "appName": "GovPay",
     "versione": "3.11.0",
     "build": "eb5dc58"
   }

Se l'applicazione non è avviata o la sua inizializzazione non è andata a buon
fine, ad esempio per un errore nella configurazione, il servizio non risponde
``200``. La sonda non verifica il database e le code di elaborazione: per
questi controlli si usano i servizi descritti nella sezione successiva (ad
esempio ``check-db``).

Esempio di healthcheck in Docker Compose:

.. code-block:: yaml

   healthcheck:
     test: ["CMD", "curl", "-f", "http://localhost:8080/govpay-api-backoffice/rs/basic/v1/info"]
     interval: 15s
     timeout: 5s
     retries: 20
     start_period: 120s

Monitoraggio GovPay
-------------------

Sono implementati dei check sui servizi gestiti da GovPay per
verificarne il corretto funzionamento. Lo stato dei check è consultabile
tramite servizi REST.

.. code-block:: text

   GET /govpay-api-backoffice/rs/basic/v1/sonde

Il servizio restituisce una panoramica dei check attivi sul sistema e
del loro stato attuale. Per ciascuno è possibile acquisirne il
dettaglio:

.. code-block:: text

   GET /govpay-api-backoffice/rs/basic/v1/sonde/{id}

dove *id* può assumere i seguenti valori:

+---------------------------------+-------------------------------------------------+
| check-db                        | Controllo operativita' del database             |
+---------------------------------+-------------------------------------------------+
| check-ntfy                      | Coda notifiche                                  |
+---------------------------------+-------------------------------------------------+
| check-tracciati                 | Coda Tracciati pendenze                         |
+---------------------------------+-------------------------------------------------+
| spedizione-promemoria           | Stato spedizione promemoria                     |
+---------------------------------+-------------------------------------------------+
| check-promemoria                | Coda spedizione promemoria                      |
+---------------------------------+-------------------------------------------------+
| check-ntfy-appio                | Coda notifiche AppIO                            |
+---------------------------------+-------------------------------------------------+
| check-gestione-promemoria       | Coda elaborazione promemoria                    |
+---------------------------------+-------------------------------------------------+
| check-elab-trac-notif-pag       | Coda tracciati notifica pagamenti               |
+---------------------------------+-------------------------------------------------+
| check-spedizione-trac-notif-pag | Coda spedizione tracciati notifica pagamenti    |
+---------------------------------+-------------------------------------------------+
| check-riconciliazioni           | Coda elaborazione riconciliazioni               |
+---------------------------------+-------------------------------------------------+
| check-rpt-scadute               | Numero RPT SANP 2.4 scadute da chiudere         |
+---------------------------------+-------------------------------------------------+
| check-recupero-rt               | Non più alimentata dalla 3.10 (vedi sotto)      |
+---------------------------------+-------------------------------------------------+
| spedizione-trac-notif-pag       | Stato spedizione tracciati notifica pagamenti   |
+---------------------------------+-------------------------------------------------+
| elaborazione-trac-notif-pag     | Stato elaborazione tracciati notifica pagamenti |
+---------------------------------+-------------------------------------------------+
| riconciliazioni                 | Stato elaborazione riconciliazioni              |
+---------------------------------+-------------------------------------------------+
| caricamento-tracciati           | Stato caricamento tracciati pendenze            |
+---------------------------------+-------------------------------------------------+
| gestione-promemoria             | Stato elaborazione promemoria                   |
+---------------------------------+-------------------------------------------------+
| update-ntfy-appio               | Stato spedizione notifiche AppIO                |
+---------------------------------+-------------------------------------------------+
| update-ntfy                     | Stato spedizione notifiche                      |
+---------------------------------+-------------------------------------------------+
| rpt-scadute                     | Stato chiusura RPT SANP 2.4 scadute             |
+---------------------------------+-------------------------------------------------+
| recupero-rt                     | Non più alimentata dalla 3.10 (vedi sotto)      |
+---------------------------------+-------------------------------------------------+

Le sonde ``check-recupero-rt`` e ``recupero-rt`` restano nell'elenco per
compatibilità, ma dalla versione 3.10 il recupero delle ricevute è svolto dal
componente esterno govpay-rt-batch e nessun processo del core le aggiorna: lo
stato del recupero si controlla sul batch (vedi più avanti).

Il dettaglio di una sonda, ad esempio ``GET /govpay-api-backoffice/rs/basic/v1/sonde/check-ntfy``,
restituisce un messaggio con questo formato:

.. code-block:: json

   {
     "id": "check-ntfy",
     "nome": "Coda notifiche",
     "stato": "ok",
     "descrizioneStato": null,
     "durataStato": null,
     "sogliaWarn": "Numero di elementi accodati: 10",
     "sogliaError": "Numero di elementi accodati: 100",
     "sogliaWarnValue": 10,
     "sogliaErrorValue": 100,
     "dataUltimoCheck": "2025-05-21T11:46:33.104+0200",
     "tipo": "Coda"
   }

con la seguente semantica:

+-----------------------------------+-----------------------------------+
| id                                | Identificativo della sonda        |
+-----------------------------------+-----------------------------------+
| nome                              | Denominazione della sonda         |
+-----------------------------------+-----------------------------------+
| stato                             | null: stato non verificato        |
|                                   |                                   |
|                                   | ok                                |
|                                   |                                   |
|                                   | warning                           |
|                                   |                                   |
|                                   | error                             |
+-----------------------------------+-----------------------------------+
| descrizioneStato                  | Descrizione informativa sullo     |
|                                   | stato assunto dal check           |
+-----------------------------------+-----------------------------------+
| durataStato                       | Tempo in millisecondi in cui il   |
|                                   | check è nello stato attuale       |
+-----------------------------------+-----------------------------------+
| sogliaWarn                        | Soglia di Warning in forma        |
|                                   | descrittiva                       |
+-----------------------------------+-----------------------------------+
| sogliaError                       | Soglia di Error in forma          |
|                                   | descrittiva                       |
+-----------------------------------+-----------------------------------+
| sogliaWarnValue                   | Valore di soglia per lo stato di  |
|                                   | warning. La semantica del valore  |
|                                   | dipende dal tipo di check: per il |
|                                   | tipo Coda è il numero di elementi |
|                                   | in coda, per il tipo Batch sono i |
|                                   | millisecondi trascorsi            |
|                                   | dall'ultima esecuzione            |
+-----------------------------------+-----------------------------------+
| sogliaErrorValue                  | Come *sogliaWarnValue* ma per lo  |
|                                   | stato di error                    |
+-----------------------------------+-----------------------------------+
| dataUltimoCheck                   | Data dell'ultima verifica del     |
|                                   | check                             |
+-----------------------------------+-----------------------------------+
| tipo                              | Tipologia di check:               |
|                                   |                                   |
|                                   | Batch: elaborazioni in esecuzione |
|                                   |                                   |
|                                   | Coda: numero degli elementi       |
|                                   | attualmente in coda               |
|                                   |                                   |
|                                   | Sistema: verifica del sistema     |
|                                   | (es. check-db)                    |
|                                   |                                   |
|                                   | Sconosciuto: tipo non riconosciuto|
+-----------------------------------+-----------------------------------+

Monitoraggio dei componenti esterni
-----------------------------------

I componenti esterni (batch, govpay-gde-api, govpay-stampe-api, govpay-console-api)
espongono lo stato tramite Spring Boot Actuator, all'indirizzo
``/actuator/health``, sulla porta di servizio o, per govpay-console-api, sulla
porta di management dedicata (predefinita 9090): la porta di ciascun componente
è indicata nel suo README. È l'endpoint usato anche dagli healthcheck
dell'esempio Docker Compose (:ref:`inst_container`).
Per i batch, inoltre, l'esito delle esecuzioni è consultabile dalla sezione
Manutenzione della console e tramite l'API REST di ciascun batch, descritta
nel README del componente.
