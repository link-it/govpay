.. _update_ambiente:

Aggiornamento di versione
=========================

GovPay viene costantemente aggiornato per la risoluzione di problemi o l'implementazione
di nuove funzionalità, pertanto può risultare necessario effettuare l'installazione di una nuova
versione nella propria piattaforma.

GovPay segue il `versionamento semantico <https://semver.org/lang/it/>`_, pertanto si presentano solitamente due casistiche:

- Aggiornamento di una patch version
- Aggiornamento di una minor version

Non tratteremo il caso di aggiornamento di una major version poichè attualmente non previste.

Aggiornamento di una patch version
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Nel caso di aggiornamento di una patch version, ad esempio per aggiornare la versione 3.1.1 alla 3.1.3,
è sufficiente sostituire i war dispiegati in Tomcat.

Si consiglia di effettuare l'aggiornamento con l'Application Server spento.

Aggiornamento di una minor version
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Nel caso di aggiornamento di una minor version oltre a sostituire gli archivi può essere necessario:

- Applicare una o più patch al database
- Aggiungere i file di Spring security alla directory di lavoro la configurazione usata lo prevede

Ad esempio, nel caso di aggiornamento dalla versione 3.9.3.p7 alla versione 3.10.0 è necessario

- Applicare la patch 3.10.0.sql
- Seguire le indicazioni della sezione :ref:`update_ambiente_310`
 
Si consiglia di effettuare le operazioni di aggiornamento con l'Application Server spento
e di eseguire un backup del DB prima di applicare le patch.

Composizione della patch di aggiornamento
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Individuare a mano quali patch applicare e in quale ordine è la parte più
soggetta a errore dell'aggiornamento. La distribuzione dei sorgenti contiene uno
script che compone in un unico file tutte le patch necessarie a portare
un'installazione da una versione a un'altra:

.. code-block:: bash

   cd src/main/resources/db
   ./build-upgrade-sql.sh <tipoDB> <versioneDA> <versioneA>
   ./build-upgrade-sql.sh postgresql 3.8.2 3.10.0

I dialetti ammessi sono ``postgresql``, ``oracle``, ``mysql``, ``sqlserver`` e
``hsql``. Lo script scrive il risultato in ``target/upgrade-sql/`` e ne elenca a
schermo il contenuto.

Le patch del core sono nominate con la versione a cui **portano**, quindi
aggiornare da X ad A significa applicare, in ordine di versione, tutte quelle
comprese fra X escluso e A incluso: chi si trova alla 3.8.2 ha già applicato
``3.8.2.sql``. L'ordinamento è per versione e non alfabetico, perché la 3.10.0
segue e non precede la 3.9.

Non tutte le versioni hanno una patch: un rilascio che non ha modificato la base
dati non ne ha, e la 3.9.3 è un caso reale. Indicarne una come estremo non è
quindi un errore, né in partenza né in destinazione: l'intervallo viene calcolato
per confronto di versione e l'ultima patch inclusa è la più alta che non superi
la destinazione. Lo script lo segnala a schermo e nell'intestazione del file
prodotto. Si ferma invece se fra le due versioni non cade alcuna patch, o se la
versione di partenza non precede quella di destinazione.

Dopo quelle del core, lo script accoda le eventuali patch dei componenti
aggiuntivi del rilascio, lette dallo SQL che accompagna ciascun componente.
Questa parte richiede accesso alla rete e a Docker; con ``--senza-componenti`` si
salta, ottenendo le sole patch del core.

Restano sempre fuori le eventuali sottodirectory di ``patch/``, per esempio
patch specifiche di singole installazioni o patch cumulative preconfezionate,
che sono un'alternativa a questo script e non un suo ingrediente. I file
presenti fra le patch il cui nome non è una versione vengono
elencati fra quelli **non inclusi**, a schermo e nell'intestazione dello script
prodotto, invece di essere scartati in silenzio.

.. note::
   Lo script vive nella distribuzione dei sorgenti, non nell'archivio prodotto
   dalla procedura di installazione: quest'ultimo contiene ``sql/gov_pay.sql`` e
   l'insieme delle patch del dialetto scelto sotto ``sql/patch/``, che sono gli
   ingredienti, non lo strumento che li compone.

Lo script composto va applicato con il client del database, in modo che
l'esecuzione si interrompa al primo errore. Su PostgreSQL:

.. code-block:: bash

   psql -v ON_ERROR_STOP=1 -h <host> -U <utente> -d <database> \
        -f target/upgrade-sql/govpay-upgrade-3.8.2-a-3.10.0-postgresql.sql

.. warning::
   Le patch non sono applicate in transazione: un errore a metà lascia applicati
   gli statement precedenti. Eseguire un backup del database prima di
   applicarle, come indicato sopra, e in caso di errore correggere la causa e
   riprendere da lì.

Migrazione dei metadati di Spring Batch
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

I batch di GovPay registrano l'esito delle proprie esecuzioni nelle tabelle
``BATCH_*`` di Spring Batch. Quando l'aggiornamento comporta un cambio di
versione del framework, quelle tabelle vanno migrate, e la migrazione è fornita
da Spring Batch stesso.

Non è inclusa per default nella patch di aggiornamento, e va chiesta
esplicitamente indicando la versione del framework di destinazione:

.. code-block:: bash

   ./build-upgrade-sql.sh postgresql 3.8.2 3.10.0 --con-migrazione-batch 6.0

Viene accodata in una sezione separata e finale dello script prodotto. Gli script
di migrazione sono cercati fra quelli che accompagnano i componenti del
rilascio, dove arrivano da Spring Batch; con ``--sql-batch <dir>`` si può
indicare una directory ``sql/spring-batch`` già disponibile, per esempio estratta
dall'archivio ``sql.zip`` di un componente o presa da ``/opt/sql`` di
un'immagine. Se la versione richiesta non è disponibile, lo script elenca quelle
presenti.

.. warning::
   Questi script trasformano tabelle ``BATCH_*`` che esistono già nella forma
   precedente: **non sono ripetibili**, e su un'installazione che non le ha, o
   che le ha già migrate, si interrompono con errore. Va richiesta solo sapendo
   in quale forma si trovano le tabelle dei metadati.

.. note::
   Un'installazione che non ha mai persistito i metadati dei batch non ha nulla
   da migrare: le tabelle vengono create nella forma corrente insieme al resto
   dello schema.

Aggiornamento da versioni precedenti la 3.5
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Il nuovo client HTTP utilizzato da GovPay ignora la configurazione del keystore e trustore della JVM. 
Risulta quindi necessario verificare che i parametri per l'autenticazione SSL, ove prevista, siano
specificati tramite Cruscotto di Backoffice nella configurazione delle Applicazioni e degli Intermediari.

Aggiornamento da versioni precedenti la 3.8
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La distribuzione standard di GovPay dalla versione 3.8.0 prevede il seguente stack applicativo:

- Java 21
- Tomcat 10/11 (dalla 3.10 è richiesto Tomcat 11, vedi :ref:`update_ambiente_310`)

I servizi sono esposti utilizzando nuove BaseUrl, di seguito il mapping con le vecchie versioni:

+---------------------------------+-------------------------------------------------+
| 3.7.x                           |  3.8.0                                          |
+---------------------------------+-------------------------------------------------+
| /govpay/frontend/api/pagopa     | /govpay-api-pagopa                              |
+---------------------------------+-------------------------------------------------+
| /govpay/frontend/api/user       | /govpay-api-user (rimossa nella 3.10)           |
+---------------------------------+-------------------------------------------------+
| /govpay/backend/api/pendenze    | /govpay-api-pendenze                            |
+---------------------------------+-------------------------------------------------+
| /govpay/backend/api/ragioneria  | /govpay-api-ragioneria                          |
+---------------------------------+-------------------------------------------------+
| /govpay/backend/api/jppapdp     | /govpay-api-jppapdp (rimossa nella 3.9.0)       |
+---------------------------------+-------------------------------------------------+
| /govpay/backend/api/backoffice  | /govpay-api-backoffice                          |
+---------------------------------+-------------------------------------------------+
| /govpay/backend/gui/backoffice  | /govpay-console                                 |
+---------------------------------+-------------------------------------------------+

.. _update_ambiente_310:

Aggiornamento da versioni precedenti la 3.10
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

L'aggiornamento alla 3.10 richiede, oltre alla sostituzione degli archivi:

- **Tomcat 11**: la 3.10 usa Jakarta EE 11 (Servlet 6.1) e non si dispiega su Tomcat 10.
- **Patch del database** ``3.10.0.sql``, disponibile per tutti i dialetti; con
  ``build-upgrade-sql.sh`` si compone insieme alle patch dei componenti del rilascio.
- **Rimozione delle API User**: il war ``govpay-api-user`` non è più distribuito e va
  rimosso dall'application server, insieme agli eventuali riferimenti alla sua base URL
  (``/govpay-api-user``).
- **Recupero delle ricevute esterno**: il recupero delle RT mancanti è svolto solo da
  govpay-rt-batch, la cui URL è richiesta dall'installer
  (``it.govpay.batch.recuperoRT.endpoint.url``); va installato e configurato come
  descritto in :ref:`inst_componenti_aggiuntivi`.
- **Componenti esterni**: gli altri batch, govpay-gde-api e la nuova console
  (govpay-console con govpay-console-api) si installano separatamente, nelle versioni
  previste dal rilascio.
- **Causale dei versamenti in chiaro**: la patch converte la causale delle pendenze,
  vedi :ref:`update_ambiente_310_causale`.

.. _update_ambiente_310_causale:

Causale dei versamenti in chiaro
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Fino alla 3.9 la colonna ``versamenti.causale_versamento`` contiene la causale
codificata in base64, preceduta da ``01``. Dalla 3.10 contiene il testo in chiaro, e
la patch ``3.10.0.sql`` converte le pendenze esistenti. Il core e i componenti che
leggono la causale (govpay-console-api, govpay-portal-api e la vista
``v_versamenti_gpd`` di govpay-aca-batch) vanno aggiornati insieme alla patch: una
versione precedente con il database convertito, o una nuova con il database non
convertito, mostra la causale in modo errato.

La vista ``v_versamenti_gpd`` si aggiorna con lo script
``sql/<dialetto>/patch/3.10.0.sql`` del pacchetto SQL di govpay-aca-batch, da
eseguire dopo la patch del core e con il batch
fermo: elimina la vista e la ricrea nella forma che legge la causale in chiaro.

**Prima della patch** si può eseguire lo script di sola lettura
``sql/<dialetto>/utility/censimento-causale-versamento.sql``. Riporta il set di
caratteri della colonna, il numero di causali per formato, quelle con un base64 non
valido e quelle con caratteri che la colonna non può rappresentare.

**Cosa converte la patch**: solo le causali nel formato atteso. Un valore non valido
resta com'è e in fondo alla patch è riportato il numero di righe ancora codificate.
Le altre colonne non cambiano, comprese la data di ultimo aggiornamento e le date di
comunicazione all'Archivio Centralizzato Avvisi. Il testo prende il set di caratteri
della colonna: su MySQL e MariaDB (tabelle ``latin1``), su SQL Server (``VARCHAR``) e
su un database Oracle non UTF-8, i caratteri che la colonna non ha diventano ``?`` o
il carattere più simile.

**Durata**: nelle prove la conversione di 1 milione di pendenze ha richiesto circa
35 secondi su PostgreSQL e 25 secondi su MySQL. Il tempo reale dipende dall'hardware
e dal carico; l'application server deve restare spento fino alla fine della patch.

- **PostgreSQL**: la conversione avanza a blocchi, con un commit per blocco, e se
  interrotta riprende da dove era arrivata rieseguendo la patch. Per questo la patch
  non va applicata in un'unica transazione (niente opzione ``-1`` di ``psql``). Al
  termine eseguire ``VACUUM (ANALYZE) versamenti``: l'aggiornamento di tutte le righe
  fa crescere la tabella e i suoi indici.
- **Oracle**: la conversione avanza a blocchi, con un commit per blocco.
- **SQL Server**: la conversione avanza a blocchi. Con il database in recovery FULL il
  log cresce durante la conversione: eseguire un backup del log, o passare
  temporaneamente in recovery SIMPLE.
- **MySQL e MariaDB**: la conversione è un solo ``UPDATE``; va previsto lo spazio per
  undo log e binlog.

Aggiornamento da versioni precedenti la 3.11
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La versione 3.11.0 introduce nel database il modello delle posizioni debitorie
dell'API v3: ogni pendenza appartiene a una posizione debitoria (tabella
``documenti``), che ha uno o più debitori (``debitori``, collegati alla
posizione da ``pd_debitori``). Ogni debitore ha le proprie opzioni di pagamento
(``opzioni_pagamento``), cioè una soluzione unica, un piano rateale o una
soluzione unica entro, oltre una soglia, ridotta o scontata. Le opzioni di una
posizione sono alternative fra loro: pagata un'opzione, le altre, di qualunque
debitore, vengono annullate.

Le API v2 continuano a funzionare sugli stessi dati e restano disponibili per
retrocompatibilità.

Requisiti del database
^^^^^^^^^^^^^^^^^^^^^^

La patch usa funzioni che non sono disponibili nelle versioni precedenti a:

- PostgreSQL 13;
- Oracle 12.2;
- SQL Server 2017.

Migrazione dei dati nella patch 3.11.0
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Oltre alle tabelle e alle colonne nuove, la patch ``3.11.0.sql`` porta i dati
esistenti nel nuovo modello:

- ogni pendenza senza posizione debitoria ne riceve una, con codice
  ``MIGR-<id della pendenza>``, la causale come descrizione e l'unità operativa
  e le date della pendenza; se la causale manca o non è leggibile, la
  descrizione è il codice della pendenza;
- le pendenze di una posizione si raggruppano per debitore (codice fiscale o
  partita IVA, senza distinzione fra maiuscole e minuscole): ogni debitore
  diventa un debitore della posizione, nell'ordine in cui compare;
- per ogni debitore vengono create le opzioni di pagamento, ricavate dal codice
  rata delle sue pendenze:

  - tutte senza codice rata: una soluzione unica;
  - codici rata numerici e distinti: un piano rateale;
  - codici di soglia distinti (es. ``ENTRO5``, ``OLTRE10``, ``RIDOTTO``,
    ``SCONTATO``): un'opzione per ciascuna pendenza;

- lo stato di ogni opzione (disponibile, attivata o annullata) deriva da quello
  delle sue pendenze; se in una posizione un'opzione risulta pagata, le opzioni
  ancora disponibili, di qualunque debitore, vengono annullate insieme alle loro
  pendenze;
- la posizione riceve dalle sue pendenze le date di creazione e di ultimo
  aggiornamento, la data di pubblicazione (la più tarda) e l'unità operativa,
  se è la stessa per tutte le pendenze;
- le date di comunicazione all'Archivio Centralizzato Avvisi (ACA) della
  posizione non vengono valorizzate: vanno decise con la migrazione di
  govpay-aca-batch, e finché restano vuote la posizione non viene inviata.

Su installazioni con molte pendenze la patch può richiedere un tempo
apprezzabile: va considerato nel pianificare la finestra di aggiornamento.

I casi che non si possono migrare, o che vanno controllati, non bloccano
l'aggiornamento: vengono elencati nella tabella ``migrazione_v3_scarti``, con il
motivo. In fondo all'esecuzione la patch riporta quanti casi ci sono per
ciascun motivo.

+------------------------------+------------------------------------------------------------+
| Motivo                       | Significato                                                |
+==============================+============================================================+
| CAUSALE_NON_DECODIFICABILE   | la causale della pendenza non è in un formato leggibile:   |
|                              | la posizione è creata, con il codice della pendenza come   |
|                              | descrizione                                                |
+------------------------------+------------------------------------------------------------+
| COLLISIONE_COD_DOCUMENTO     | il codice ``MIGR-<id>`` è già usato da un'altra posizione: |
|                              | la pendenza non è migrata                                  |
+------------------------------+------------------------------------------------------------+
| DEBITORE_ASSENTE             | la pendenza non ha il codice fiscale del debitore: non è   |
|                              | migrata                                                    |
+------------------------------+------------------------------------------------------------+
| COD_RATA_ANOMALO             | i codici rata delle pendenze di un debitore non rientrano  |
|                              | in nessuno dei casi previsti: non sono migrate             |
+------------------------------+------------------------------------------------------------+
| NON_COLLEGABILE              | pendenza aggiunta dalle API v2 a un debitore già migrato,  |
|                              | che non si può collegare con certezza a una sua opzione    |
+------------------------------+------------------------------------------------------------+
| UO_DISCORDANTE               | le pendenze della posizione hanno unità operative diverse: |
|                              | la posizione è migrata senza unità operativa, da assegnare |
|                              | a mano                                                     |
+------------------------------+------------------------------------------------------------+
| DEBITORE_SENZA_OPZIONI       | un debitore della posizione non ha opzioni di pagamento    |
+------------------------------+------------------------------------------------------------+

Dopo l'aggiornamento:

1. consultare ``migrazione_v3_scarti``;
2. correggere i dati indicati;
3. rieseguire la patch ``3.11.0.sql``.

La patch è rieseguibile: le strutture già presenti non vengono ricreate, e la
migrazione considera solo le pendenze non ancora migrate. A ogni esecuzione la
tabella degli scarti viene svuotata e riempita di nuovo.

A bonifica conclusa la tabella degli scarti non serve più e si elimina:

.. code-block:: sql

   DROP TABLE migrazione_v3_scarti;

Riallineamento al passaggio all'API v3
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Fra l'aggiornamento alla 3.11.0 e il passaggio delle applicazioni all'API v3,
le API v2 continuano a creare e aggiornare pendenze senza aggiornare le opzioni
di pagamento. Al momento del passaggio va quindi eseguito, una volta, lo script
di riallineamento. Lo script:

- collega a un debitore già migrato le pendenze aggiunte nel frattempo, quando
  l'opzione del debitore a cui appartengono è univoca: una rata nuova di un
  piano rateale o una pendenza senza rata di una soluzione unica;
- aggiorna lo stato delle opzioni e la data di ultimo aggiornamento delle
  posizioni migrate;
- migra le pendenze create dopo l'aggiornamento, con le stesse regole della
  patch.

Si trova in ``sql/<tipoDB>/migrazione/riallineamento-v3.sql``, sia nell'archivio
prodotto dalla procedura di installazione sia nei sorgenti
(``src/main/resources/db/sql/<tipoDB>/migrazione/``). Lo SQL allegato ai rilasci
lo contiene come ``govpay-<versione>-riallineamento-v3-<tipoDB>.sql``. Non fa
parte dello script prodotto da ``build-upgrade-sql.sh``, che compone solo le
patch.

Come la patch, è rieseguibile e riempie ``migrazione_v3_scarti`` con i casi che
non riesce a sistemare: anche qui si correggono e lo si riesegue.

Va eseguito con il client del database in modo che si interrompa al primo
errore, come indicato nella sua intestazione:

- PostgreSQL: ``psql -v ON_ERROR_STOP=1``;
- MySQL e MariaDB: il client ``mysql`` senza ``--force``;
- Oracle: ``WHENEVER SQLERROR EXIT FAILURE``;
- SQL Server: ``sqlcmd -b``.
