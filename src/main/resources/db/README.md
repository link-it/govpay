# Schema e patch SQL: nomi dei dialetti fra i repository

Questo documento registra come si chiamano i dialetti di database nei repository GovPay e
come vanno messi in corrispondenza. Serve a chi scrive strumenti che raccolgono script SQL da
piu' repository: la corrispondenza non e' sempre per nome uguale.

Nessun repository va rinominato per allinearsi: i nomi delle directory coincidono con valori
di configurazione presenti in installazioni gia' distribuite, e cambiarli imporrebbe una
modifica di configurazione ai deployment esistenti. La differenza si risolve in lettura,
con la tabella qui sotto.

## Nome canonico

Il nome canonico di ciascun dialetto e' quello usato da questo repository, e coincide con i
valori accettati da `govpay-docker/build_image.sh` e dall'installer
(`setup/core/installer/setup/antinstall-config.xml`):

| Canonico     | DBMS                        |
|--------------|-----------------------------|
| `postgresql` | PostgreSQL                  |
| `oracle`     | Oracle                      |
| `mysql`      | MySQL / MariaDB             |
| `sqlserver`  | SQL Server                  |
| `hsql`       | HyperSQL, sviluppo e test   |

`mariadb` non e' un dialetto a se': usa gli script `mysql`. Gli script di inizializzazione dei
batch applicano questa equivalenza esplicitamente.

## Corrispondenza per repository

Directory dei dialetti effettivamente presenti, sotto la radice SQL indicata.

| Repository               | Radice SQL                    | Dialetti                                                | Note                     |
|--------------------------|-------------------------------|---------------------------------------------------------|--------------------------|
| `govpay`                 | `src/main/resources/db/sql`   | postgresql, oracle, mysql, sqlserver, `hsql`            | riferimento              |
| `govpay-console-api`     | `src/main/resources/db/sql`   | postgresql, oracle, mysql, sqlserver, `hsql`            | allineato                |
| `govpay-aca-batch`       | `src/main/resources/sql`      | postgresql, oracle, mysql, sqlserver, `hsql`            | allineato                |
| `govpay-fdr-batch`       | `src/main/resources/sql`      | postgresql, oracle, mysql, sqlserver, **`hsqldb`**      | vedi deroga              |
| `govpay-iban-batch`      | `src/main/resources/sql`      | postgresql, oracle, mysql, sqlserver, **`hsqldb`**      | vedi deroga              |
| `govpay-maggioli-jppa`   | `src/main/resources/sql`      | postgresql, oracle, mysql, sqlserver, **`hsqldb`**      | vedi deroga              |
| `govpay-notify-batch`    | `src/main/resources/sql`      | postgresql, oracle, mysql, sqlserver, **`hsqldb`**      | vedi deroga              |
| `govpay-rt-batch`        | `src/main/resources/sql`      | postgresql, oracle, mysql, sqlserver, **`hsqldb`**      | vedi deroga              |
| `govpay-tracciati-batch` | `src/main/resources/sql`      | postgresql, oracle, mysql, sqlserver, **`hsqldb`**      | vedi deroga              |

Due radici SQL diverse: `db/sql` in questo repository e in `govpay-console-api`,
`sql` nei batch. Anche questa differenza va gestita in lettura.

## Deroga: hsqldb

Sei repository usano `hsqldb` dove il canonico e' `hsql`. La deroga e' mantenuta
deliberatamente e non va corretta con una rinomina, perche' il nome della directory non e'
solo un nome: in `docker/commons/init_<modulo>_db.sh` la directory viene scelta con

```sh
SQL_DIR="${GOVPAY_DB_TYPE}"
[ "${GOVPAY_DB_TYPE}" == "mariadb" ] && SQL_DIR="mysql"
```

cioe' la directory **e'** il valore della variabile d'ambiente. Rinominarla richiederebbe di
cambiare `GOVPAY_DB_TYPE` in tutti i deployment che valgono `hsqldb`, oppure di introdurre un
alias in sei script: in entrambi i casi si toccherebbe materiale gia' distribuito per una
differenza che riguarda solo il dialetto di sviluppo e test.

### Regola per gli strumenti

Chi raccoglie script SQL da piu' repository normalizza il nome in lettura:

| Trovato nel repository | Dialetto canonico |
|------------------------|-------------------|
| `hsql`                 | `hsql`            |
| `hsqldb`               | `hsql`            |
| `mariadb`              | `mysql`           |

La normalizzazione vale solo per la lettura. Nessuno strumento deve riscrivere i nomi nei
repository di origine.

## Nomi dei file, non allineati

Oltre al dialetto differiscono i nomi dei file con la stessa funzione. Anche questi vanno
risolti in lettura, non rinominati:

| Funzione                          | Nomi in uso                                  |
|-----------------------------------|----------------------------------------------|
| creazione schema del modulo       | `create-db.sql`, `create.sql`                |
| svuotamento dati                  | `delete.sql`, `delete-db.sql`                |
| eliminazione schema               | `drop.sql`, `drop-db.sql`                    |
| schema metadati Spring Batch      | `spring-batch/schema-<vendor>.sql`           |
| pulizia dati Spring Batch         | `spring-batch-cleanup.sql`                   |

Le prime tre voci non hanno un nome unico fra i repository; le ultime due si. Un raccoglitore
deve quindi cercare per funzione con piu' nomi ammessi, non per nome esatto, e non deve
assumere che i file esistano: la presenza varia per modulo.

Lo schema dei metadati di Spring Batch non e' piu' mantenuto nei repository dei batch: il
profilo maven `dist`, definito in `govpay-bom`, lo estrae verbatim da `spring-batch-core` e lo
deposita in `sql/spring-batch/` dentro `sql.zip`, quindi in `/opt/sql/spring-batch`
dell'immagine. Due conseguenze per chi legge quello SQL:

- i nomi dei vendor sono quelli di upstream, quindi `schema-hsqldb.sql` e
  `schema-mariadb.sql`, e non esiste `schema-hsql.sql`: la normalizzazione dei dialetti serve
  anche qui;
- accanto agli `schema-<vendor>.sql` arrivano, perche' il profilo estrae `schema-*.sql` e
  `migration/**` senza distinguere, anche gli `schema-drop-<vendor>.sql` e l'albero
  `migration/`. Non vanno inclusi in uno script di installazione.

I repository passati al profilo `dist` portano inoltre un `sql/VERSION` con le versioni di
progetto, `spring-batch` e `govpay-common` con cui lo SQL e' stato prodotto. Con lo schema
preso da upstream, due componenti hanno lo stesso schema dei metadati se e solo se dichiarano
la stessa versione della libreria: e' il modo piu' diretto per verificarlo.

Fino a quando tutte le immagini non sono ricostruite restano in circolazione artefatti con la
forma precedente, `<dialetto>/tabelle_batch-create.sql` accanto a
`<dialetto>/tabelle_batch-drop.sql`. Un raccoglitore deve accettare entrambe le forme e
preferire quella upstream.

| Repository               | creazione                       | svuotamento      | eliminazione   |
|--------------------------|---------------------------------|------------------|----------------|
| `govpay-aca-batch`       | `create.sql` e `create-db.sql`  | assente          | assente        |
| `govpay-fdr-batch`       | `create.sql`                    | `delete.sql`     | `drop.sql`     |
| `govpay-iban-batch`      | `create-db.sql`                 | `delete.sql`     | `drop.sql`     |
| `govpay-maggioli-jppa`   | `create-db.sql`                 | `delete-db.sql`  | `drop-db.sql`  |
| `govpay-rt-batch`        | `create-db.sql`                 | assente          | assente        |
| `govpay-tracciati-batch` | assente                         | assente          | assente        |
| `govpay-notify-batch`    | assente                         | assente          | assente        |

`govpay-tracciati-batch` e `govpay-notify-batch` non definiscono struttura propria: la sola
struttura che portano e' quella dei metadati di Spring Batch, che dal passaggio al profilo
`dist` non e' piu' nel loro albero sorgente ma viene estratta dalla libreria in fase di
packaging. `govpay-aca-batch` contiene entrambi i nomi per la creazione e definisce una vista
sulle tabelle del core anziche' tabelle proprie.

## Raccolta dello SQL di un rilascio

`collect-release-sql.sh` compone lo SQL di un rilascio in un unico script per
dialetto, che la pipeline allega alla GitHub Release del core come
`govpay-sql-<tag>.zip`.

Le versioni dei componenti stanno in `release-components.env`, versionato: va
aggiornato nello stesso commit che porta la versione del core, cosi' la
composizione di ogni rilascio resta registrata in git e rivedibile in una pull
request. Una versione vuota significa "non fa parte di questo rilascio".

Per i rilasci precedenti alla nascita di questo strumento la composizione non e'
registrata da nessuna parte, perche' il raccoglitore e' nato sulla 3.10.x e su
`3.9.x` quel file non esiste. Per quelli si usa un file a parte, con `--components`:

```console
./collect-release-sql.sh --core 3.9.3 --mode componenti \
    --components release-components-3.9.3.env --dialects postgresql
```

Oggi esiste `release-components-3.9.3.env`, con i componenti della linea 1.x. E'
il modo per ricostruire lo SQL di un'installazione ferma a quel rilascio senza
rimettere insieme le versioni a mano ogni volta.

### Rilascio o sviluppo

Il valore di ciascun componente puo' essere di tre forme, perche' i casi
sono diversi:

| Valore | Da dove prende lo SQL | Quando |
|---|---|---|
| `<tag>` | asset **`sql.zip`** della GitHub Release | rilascio: l'artefatto pubblicato non cambia piu' |
| `image:<rif>` | `/opt/sql` dell'**immagine docker** | sviluppo: e' la forma da preferire |
| `branch:<nome>` | archivio del branch, l'albero sorgente | quando non c'e' ne' rilascio ne' immagine |

In pratica sul branch di sviluppo del core i valori sono `image:<tag>` delle
immagini dev, e nel commit che prepara il rilascio diventano i tag dei rilasci.

`image:` e' preferibile a `branch:` in sviluppo per due ragioni: lo SQL e'
quello che accompagna il binario effettivamente in esecuzione, e la versione e'
esplicita nel tag invece di essere lo stato mutevole di un branch. Un
riferimento senza `/` viene espanso come `linkitaly/govpay-<nome>-dev:<tag>`,
la stessa convenzione usata per le immagini dev del core; il prefisso si cambia
con `DOCKER_DEV_PREFIX` e il percorso interno con `DOCKER_SQL_PATH`.

Uno script che contiene componenti presi da un branch **non e' riproducibile**,
e lo dichiara nella propria intestazione. Anche la provenienza da immagine e'
annotata, con il riferimento completo.

Nessuna forma richiede autenticazione verso GitHub: i repository
`link-it/govpay*` sono pubblici, quindi bastano `curl`, `unzip` e `tar`, e
`curl` non serve affatto se tutti i componenti arrivano da immagini. `GH_TOKEN`,
se presente nell'ambiente, alza soltanto il limite di richieste dell'API
GitHub, che in anonimo e' di 60 all'ora per indirizzo IP.

Non tutte le immagini contengono lo SQL: quella di `console-api` ha `/opt/sql`
vuota, perche' il suo Dockerfile non lo copia. In quel caso il componente viene
saltato con una nota, come per un rilascio senza `sql.zip`.

Un riferimento inesistente, tag o branch, e' un **errore**: tipicamente una
versione sbagliata nel file, e proseguire produrrebbe uno script a cui manca un
componente senza che si veda. Un rilascio che esiste ma non ha `sql.zip` e'
invece legittimo: il componente viene saltato, annotandolo nel riepilogo e
nell'intestazione dello script prodotto.

Ordine di concatenazione, che non e' arbitrario:

1. **il core**, perche' definisce le tabelle su cui gli altri poggiano — per
   esempio `create-db.sql` di `aca-batch` crea viste su `versamenti`;
2. **le tabelle di Spring Batch**, una volta sola;
3. **i componenti**, in ordine alfabetico.

Quattro modalita':

| `--mode` | Sezione core | Usata da |
|---|---|---|
| `install` | baseline `gov_pay.sql` | rilascio, installazione da zero |
| `upgrade` | `patch/<versione>.sql` | rilascio, aggiornamento di un'installazione |
| `both` | entrambe, in due script | il job `release` della pipeline GitHub |
| `componenti` | **nessuna** | `jenkins.install.sh`, dove il core lo applica l'installer |

La modalita' `componenti` esiste perche' `prepareSetup.sh` copia
`src/main/resources/db/sql/*` dentro l'installer: `dist/sql/gov_pay.sql` e' lo
stesso file che il raccoglitore userebbe come sezione core, e applicarli
entrambi duplicherebbe lo schema. Lasciando il core all'installer, inoltre, la
testsuite installa dall'artefatto prodotto e non dai sorgenti.

In `jenkins.install.sh` questa modalita' sostituisce i file che erano copiati a
mano in `/etc/govpay/docker/<versione>/sql/` — `batch-aca.sql`, `batch-fdr.sql`
e `tabelle_batch-create.sql` — che stavano fuori da git, su una macchina.

### Lo schema dei metadati di Spring Batch

Concatenarlo ingenuamente lo emetterebbe una volta per componente e il secondo
`CREATE TABLE` farebbe fallire lo script, quindi viene deduplicato. Il confronto
e' sul contenuto normalizzato, perche' alcune copie differiscono solo per il
newline finale e sarebbe rumore.

Il raccoglitore lo cerca in due forme, in questo ordine:

1. `sql/spring-batch/schema-<vendor>.sql`, estratto da `spring-batch-core` dal
   profilo `dist`;
2. `sql/<dialetto>/tabelle_batch-create.sql`, la copia che i repository
   mantenevano a mano.

La prima ha la precedenza, perche' e' la sorgente autorevole: un componente che
avesse entrambe usa quella. La seconda resta supportata finche' sono in
circolazione immagini anteriori al passaggio.

Con lo schema preso da upstream la deriva fra i componenti non e' piu' possibile
per costruzione, ma due componenti possono ancora pinnare versioni diverse della
libreria attraverso `govpay-bom`, e in quel caso gli schemi divergono di nuovo.
Il raccoglitore lo rileva su due piani: confronta le versioni dichiarate in
`sql/VERSION`, e confronta il contenuto. Include la variante di **maggioranza** e
segnala le altre, sia a schermo sia come commento nello script prodotto: dare a
un batch lo schema di un'altra versione del framework non puo' essere una scelta
silenziosa. Quando le due varianti hanno **origine** diversa — una upstream e una
copia locale — il commento lo dice esplicitamente, perche' in quel caso il
problema non e' il framework ma un'immagine da ricostruire.

Se **nessun** componente fornisce lo schema, il raccoglitore lo segnala a schermo
e nello script invece di omettere la sezione in silenzio. Il caso tipico e' un
componente indicato con `branch:<nome>`: da quando lo schema e' prodotto in fase
di packaging, nell'albero sorgente non c'e' piu', quindi da un branch non si
ottiene. Per i batch servono `image:<tag>` o il tag di un rilascio.

### File inclusi ed esclusi

Inclusi: `create-db.sql`, `create.sql` o `console-api-schema.sql` — cercati per
funzione, perche' i nomi non sono uniformi — e un solo schema dei metadati di
Spring Batch. Esclusi sempre, perche' in uno script di installazione
distruggerebbero dati o non c'entrano: `delete*.sql`, `drop*.sql`,
`tabelle_batch-drop.sql`, `spring-batch-cleanup.sql`,
`spring-batch-6.0-migration.sql`, `utils.sql`, e fra i file che arrivano da
upstream in `sql/spring-batch` gli `schema-drop-<vendor>.sql` e l'albero
`migration/**`.

La ricerca e' per file e non per directory: in almeno un repository esiste una
`hsql/` accanto alla `hsqldb/` tracciata, e fissare la directory per nome faceva
sparire il contenuto vero.

## Patch di aggiornamento fra due versioni

`build-upgrade-sql.sh` compone in un unico script tutte le patch necessarie a
portare un'installazione da una versione a un'altra:

```console
./build-upgrade-sql.sh <tipoDB> <versioneDA> <versioneA> [opzioni]
./build-upgrade-sql.sh postgresql 3.8.2 3.10.0
```

Le patch del core sono nominate con la versione a cui **portano**, quindi
aggiornare da X ad A significa applicare, in ordine di versione, tutte le `v`
con `X < v <= A`. La versione di partenza e' esclusa: chi e' alla 3.8.2 ha gia'
applicato `3.8.2.sql`.

L'ordinamento e' per versione e non lessicografico, perche' `3.9 < 3.9.2 <
3.10.0` e `3.1-rc1 < 3.1.1`: con un ordinamento alfabetico la 3.10.0 finirebbe
prima della 3.9.

### Cosa include e cosa no

Vengono considerate solo le patch il cui nome e' una versione, nella forma
`<cifre>[.<cifre>...][-rc<n>]`. Il filtro non e' pedanteria: nella stessa
directory convivono file che versioni non sono, per esempio
`oracle/patch/3.8_aca.sql`, che e' la patch di un componente depositata fra
quelle del core e non e' collocabile in un intervallo di versioni. Questi file
vengono elencati fra quelli **non inclusi**, a schermo e nell'intestazione dello
script, invece di essere scartati in silenzio.

Restano fuori anche:

- `patch/clienti/`, specifiche di singole installazioni;
- le directory di patch cumulative preconfezionate come `patch/3.8.2_to_3.9.2/`,
  che sono un'alternativa a questo script, non un suo ingrediente.

### Patch dei componenti aggiuntivi

Dopo quelle del core lo script aggiunge le patch dei componenti del rilascio,
cercate in `<dialetto>/patch/` dentro lo SQL che accompagna ciascun componente.
Lo SQL e' ottenuto invocando `collect-release-sql.sh`, quindi valgono le stesse
tre sorgenti e le versioni dichiarate in `release-components.env`: non c'e' una
seconda implementazione della lettura da immagine o da rilascio.

Un componente senza patch non e' un errore e viene annotato. Alla data di
scrittura **nessuno degli otto componenti ne ha**: la ricerca e' predisposizione,
e la convenzione attesa e' la stessa del core, cioe' un file per versione sotto
`<dialetto>/patch/`.

Se la lettura dello SQL dei componenti non riesce — docker assente, immagine non
disponibile, rete — lo script **non** si ferma: le patch del core sono l'esito
essenziale, e il motivo del fallimento e' nel log indicato a schermo. Con
`--senza-componenti` la ricerca si salta del tutto.

### Ordine di applicazione

1. le patch del **core**, in ordine di versione;
2. le patch dei **componenti**, in ordine di versione, perche' poggiano su
   strutture che le prime possono creare o modificare;
3. in coda e separata, la migrazione dei metadati di Spring Batch, se richiesta.

L'intestazione dello script elenca le patch incluse nell'ordine in cui vanno
applicate, e avverte che non vanno riordinate.

### Migrazione dei metadati di Spring Batch

Con `--con-migrazione-batch <versione>` lo script accoda la migrazione dei
metadati di Spring Batch alla versione indicata del framework, per esempio:

```console
./build-upgrade-sql.sh postgresql 3.8.2 3.10.0 --con-migrazione-batch 6.0
```

Non e' inclusa per default, e non lo e' nemmeno con i componenti: va chiesta
sapendo da quale forma si parte. Gli script sono di **upstream**, estratti da
`spring-batch-core` dal profilo `dist` e spediti in
`sql/spring-batch/migration/<versione>/migration-<vendor>.sql` dentro `sql.zip`,
quindi in `/opt/sql` nelle immagini dei batch; qui non sono duplicati. Sono
cercati, in ordine: la directory indicata con `--sql-batch`, lo SQL dei
componenti, `/opt/sql/spring-batch`. Se la versione chiesta non c'e', lo script
elenca quelle disponibili e i vendor presenti per quella versione.

Trasformano tabelle `BATCH_*` che esistono gia' nella forma anteriore, quindi
**non sono idempotenti** e su un'installazione che non le ha, o che le ha gia'
migrate, falliscono. La cosa e' scritta a schermo, nell'intestazione dello script
e nella sezione che le contiene, che e' l'ultima e resta separata dalle patch
nostre.

Il nome del vendor e' quello di upstream, dove `hsql` si chiama `hsqldb`. Per il
dialetto `mysql` viene usato `migration-mysql.sql` **anche su MariaDB**, e non il
`migration-mariadb.sql` che upstream spedisce: quello usa `RENAME SEQUENCE`, che
in MariaDB non esiste. Verificato su MariaDB 11.8, dove e' un errore di sintassi,
mentre `RENAME TABLE` del file mysql rinomina la sequence conservandola come
sequence.

Alla data di scrittura nessuna installazione GovPay dovrebbe averne bisogno: fino
alla 2.0.4 di `govpay-common` i metadati non venivano persistiti affatto, perche'
Spring Boot forniva un `ResourcelessJobRepository`, e il vecchio
`tabelle_batch-create.sql` non esiste piu' in nessun repository. Le tabelle
vengono create da zero nella forma della `spring-batch.version` del bom.

### Controlli sugli estremi

Un intervallo vuoto o rovesciato e' quasi sempre un errore di invocazione, e
proseguire produrrebbe uno script vuoto che sembra valido: lo script si ferma se
`versioneDA` non precede `versioneA`, e se fra le due non cade alcuna patch,
elencando in quel caso le versioni disponibili.

Che un estremo non abbia una patch invece **non** e' un errore, e vale allo
stesso modo per la partenza e per la destinazione: una versione puo' non avere
una patch semplicemente perche' quel rilascio non ha toccato la base dati. La
3.9.3 e' un caso reale. L'intervallo si calcola comunque per confronto di
versione, quindi l'ultima patch inclusa e' la piu' alta che non superi la
destinazione, e lo script lo dice a schermo e nell'intestazione dello script
prodotto, insieme all'elenco delle versioni disponibili.

Per la sola `versioneDA` l'avviso e' anche un promemoria: non e' verificabile da
qui che l'installazione sia davvero a quella versione.

## Migrazione al modello v3 (3.11.0)

La patch `patch/3.11.0.sql` di ogni dialetto, oltre a creare le tabelle e le
colonne del modello v3 delle posizioni debitorie (Issue #901), migra i dati v2:
la sezione che inizia con il marcatore `-- Migrazione dei dati al modello v3`
segue le regole degli script `migrazione/05` e `06` di govpay-common-pendenze:
le pendenze di un documento si raggruppano per debitore, e ogni debitore ha una
riga in `debitori`, una in `pd_debitori` e le proprie opzioni di pagamento. Le
date ACA di `documenti` non si migrano. I casi non migrabili, o da controllare,
finiscono in `migrazione_v3_scarti`, che non e' in `gov_pay.sql` e si elimina a
bonifica conclusa; in fondo la patch riporta quanti sono per motivo. La patch e'
rieseguibile.

Le colonne `data_creazione` e `data_ultimo_aggiornamento` di `documenti` nascono
nella patch con il valore `1970-01-01` sulle righe esistenti, che la migrazione
sostituisce con le date dei versamenti; subito dopo il DEFAULT diventa
`CURRENT_TIMESTAMP`, come in `gov_pay.sql`.

Su HSQL la migrazione termina con un `COMMIT`: SqlTool, senza, annulla le
modifiche a fine script.

Al passaggio all'API v3 si esegue `<dialetto>/migrazione/riallineamento-v3.sql`,
che recupera le modifiche fatte dalle API v2 dopo l'aggiornamento (pendenze
aggiunte a un debitore gia' migrato, stato delle opzioni) e poi ripete la stessa
sezione di migrazione. La sezione e' scritta due volte, nella patch e
nel riallineamento: si modifica nella patch e si ricopia, dal marcatore fino
alla fine del file. `check-riallineamento-v3.sh` verifica che le due copie
coincidano nei 5 dialetti:

```console
./check-riallineamento-v3.sh
```

Il riallineamento non e' una patch: `build-upgrade-sql.sh` non lo include, e
`collect-release-sql.sh`, nelle modalita' `upgrade` e `both`, lo copia a parte
come `govpay-<versione>-riallineamento-v3-<dialetto>.sql`. L'installer lo
contiene sotto `sql/<dialetto>/migrazione/`.

Requisiti: PostgreSQL 13 (`gen_random_uuid`), Oracle 12.2 (`LISTAGG ... ON
OVERFLOW TRUNCATE`), SQL Server 2017 (`STRING_AGG`). La decodifica della causale
v2 (`'01 ' || base64(UTF-8)`) e' scritta per ogni dialetto e restituisce NULL,
invece di interrompere lo script, su un testo che non si decodifica.

## Svecchiamento del database

Lo svecchiamento e' diviso in **sezioni**, una per area di dati, e ciascuna e' uno
script SQL a se' in `sql/<dialetto>/svecchiamento/`, accanto a `patch/`:

| Sezione | File | Cosa elimina | Retention di default |
|---|---|---|---|
| `eventi` | `eventi.sql` | il giornale degli eventi, per eta' | 3 mesi |
| `tracciati` | `tracciati.sql` | tracciati completati, con operazioni ed eventi collegati | 1 mese |
| `spring-batch` | `spring-batch.sql` | i metadati delle esecuzioni dei batch | 3 mesi |
| `rendicontazioni` | `rendicontazioni.sql` | flussi di rendicontazione per data di acquisizione, con rendicontazioni ed eventi collegati | 24 mesi |
| `pendenze_scadute_non_pagate` | `pendenze_scadute_non_pagate.sql` | pendenze `NON_ESEGUITO` scadute, senza rendicontazioni ne' pagamenti, con voci, RPT, notifiche, promemoria, stampe, allegati e operazioni collegate | 12 mesi |

La divisione non e' estetica: ogni installazione ha cose diverse da svecchiare, e
comporre le sezioni volute e' piu' onesto che avere un unico script da commentare
a mano. Ogni file e' eseguibile da solo con il client del database, e porta il
proprio parametro di retention scritto dentro.

`svecchiamento-db.sh` compone le sezioni richieste, con la retention passata da
fuori, e le esegue:

```console
# tutte le sezioni, con la retention di default di ciascuna
./svecchiamento-db.sh postgresql

# le sezioni indicate, con la retention di default di ciascuna
./svecchiamento-db.sh postgresql --sezioni eventi,tracciati

# le sezioni indicate, con la retention in mesi indicata per sezione
./svecchiamento-db.sh postgresql --sezioni eventi,tracciati --retention-eventi 2 --retention-tracciati 1

# le sezioni indicate, con i filtri della sezione rendicontazioni
./svecchiamento-db.sh postgresql --sezioni rendicontazioni,pendenze_scadute_non_pagate --solo-non-incassati
```

Le opzioni di retention hanno la forma `--retention-<sezione>`, con il nome della
sezione esattamente come in `--sezioni`: `--retention-eventi`,
`--retention-tracciati`, `--retention-spring-batch`,
`--retention-rendicontazioni` e `--retention-pendenze_scadute_non_pagate`, in
mesi. Ciascuna vale solo per una
sezione tra quelle eseguite: indicarla per una sezione esclusa da `--sezioni` e'
un errore, non un'opzione ignorata. I parametri di connessione (`--host`, `--db`,
`--user`, `--password`, o le variabili `GOVPAY_DB_*`) si aggiungono a ciascuna
forma.

Con `--sezioni` si sceglie un sottoinsieme, separato da virgola. L'ordine resta
sempre quello della tabella qui sopra, comunque lo si scriva: il giornale va per
primo perche' e' la tabella piu' grande, e sfoltirlo rende meno costose le
`DELETE` della sezione tracciati, che su `eventi` passano da una sottoquery.

L'esito non dipende dall'ordine: cio' che viene cancellato e' l'unione dei due
criteri, gli eventi piu' vecchi della retention e quelli collegati ai tracciati
scaduti, e l'unione non cambia a seconda di quale si applica prima.

Le rendicontazioni vengono prima delle pendenze scadute, e qui l'ordine conta:
quella sezione esclude le pendenze con voci rendicontate, e cancellati i flussi
vecchi, le pendenze che rendicontavano diventano cancellabili nella stessa
esecuzione.

Con `--solo-sql` lo script viene composto e non eseguito, e in quel caso i
parametri di connessione non servono.

### Simulazione (`--dry-run`)

Con `--dry-run` lo svecchiamento viene eseguito sul database, ma ogni sezione
termina con `ROLLBACK` invece di `COMMIT`: l'output riporta quante righe ogni
`DELETE` cancellerebbe, e il database non viene modificato. Si aggiunge a
qualsiasi delle forme sopra:

```console
./svecchiamento-db.sh postgresql --sezioni eventi,tracciati --retention-eventi 2 --dry-run
```

La simulazione passa per le stesse `DELETE` dell'esecuzione vera, con gli stessi
vincoli e le stesse chiavi esterne: un errore che la simulazione incontra si
ripresenterebbe nell'esecuzione. Non chiede conferma, perche' non modifica nulla;
ma come l'esecuzione vera tiene bloccate le righe interessate finche' la sezione
e' aperta, e su un'installazione in esercizio va lanciata negli stessi orari.

Le righe cancellate le riportano psql e sqlcmd da soli, sqlplus con
`SET FEEDBACK ON`; su mysql e hsql, i cui client non le riportano, il compositore
aggiunge dopo ogni `DELETE` una `SELECT` di `ROW_COUNT()` e di
`DIAGNOSTICS(ROW_COUNT)`. Su postgresql il `VACUUM ANALYZE` finale non viene
eseguito, e su hsql la sezione si apre con `SET AUTOCOMMIT FALSE`, per non
dipendere dal default di SqlTool.

Il compositore sostituisce l'unico `COMMIT` che chiude ogni sezione, e verifica
che ce ne sia esattamente uno: una simulazione che committasse sarebbe
l'errore peggiore possibile, e uno script di sezione scritto diversamente fa
fallire la composizione. Lo script composto si chiama
`govpay-svecchiamento-<dialetto>-dry-run.sql`, e con `--solo-sql` lo si puo'
leggere prima di eseguirlo.

### Retention

Il default di ogni sezione sta nel suo script e non e' duplicato altrove: senza
`--retention-<sezione>` lo script passa invariato, e il compositore si limita a
leggere il valore per riportarlo. Con l'opzione, la riga del parametro viene
sostituita nell'idioma del dialetto — `\set`, `DEFINE`, `SET @`, `DECLARE @`, e
su hsql i letterali dentro le `DELETE`, perche' HSQLDB non ha variabili negli
script.

La sostituzione e' verificata due volte: che la riga da sostituire ci sia, e che
il valore chiesto compaia nel risultato. Serve perche' il caso peggiore non e'
l'errore ma il silenzio: uno script di sezione che cambiasse nome o idioma del
parametro, senza il controllo, produrrebbe uno svecchiamento che si esegue
regolarmente ignorando l'opzione.

### I metadati Spring Batch

`spring-batch.sql` replica il corpo degli script di svecchiamento dei metadati di
`govpay-common`, che restano la versione di riferimento: la' la soglia e' una
data assoluta passata dall'esterno, qui e' una retention in mesi come per le
altre sezioni. E' una duplicazione consapevole, e il prezzo per averla e' che
**se cambia la struttura delle tabelle `BATCH_*` vanno allineati**: la nota sta
in testa a ciascuno dei cinque file.

Il guadagno e' che il compositore non dipende piu' da docker, dalla rete o da una
copia di `govpay-common` per svecchiare: tutto quello che serve e' nel
repository, accanto alle patch.

### Le pendenze scadute non pagate

`pendenze_scadute_non_pagate.sql` elimina le pendenze in stato `NON_ESEGUITO` con
`data_scadenza` anteriore alla retention. Ne esclude quelle con anche una sola voce
rendicontata o un pagamento, sulle voci o sulle RPT: le loro righe sono
referenziate da flussi e incassi, che lo svecchiamento non tocca. I documenti a cui
le pendenze appartengono restano: un documento raggruppa piu' pendenze, e non e'
detto che siano tutte scadute.

Su postgresql, mysql e sqlserver gli id vengono raccolti una volta in una tabella
temporanea; su oracle e hsql il criterio e' ripetuto in ogni `DELETE`, ed e'
corretto perche' resta stabile durante la cancellazione. Su postgresql la sezione
chiude con un `VACUUM ANALYZE` delle tabelle svecchiate.

### Le rendicontazioni

`rendicontazioni.sql` elimina i flussi di rendicontazione (`fr`) con
`data_acquisizione` anteriore alla retention, e per ciascuno, nell'ordine imposto
dalle chiavi esterne, gli eventi collegati al flusso, le sue rendicontazioni e il
flusso stesso con il suo XML. Gli eventi del flusso vengono cancellati per primi
anche quando la sezione `eventi` e' attiva: non e' detto che lo sia, e le due
cancellazioni convivono, perche' qui si tolgono solo gli eventi che
impedirebbero di cancellare il flusso.

Pagamenti, pendenze e incassi restano: sono loro a essere referenziati dalle
rendicontazioni e dai flussi, non il contrario. Il rischio di riacquisire un
flusso cancellato non c'e': pagoPA conserva i flussi per 30 giorni, molto meno
di qualsiasi retention sensata.

Di default si cancella tutto cio' che la data seleziona. Due opzioni restringono
la selezione, e indicate entrambe valgono insieme:

| Opzione | Flussi cancellati |
|---|---|
| `--solo-obsoleti` | solo quelli con `obsoleto` vero, cioe' le revisioni precedenti di un flusso ripubblicato |
| `--solo-non-incassati` | solo quelli senza `id_incasso`, cioe' non riconciliati con un incasso |

```console
# tutti i flussi acquisiti da piu' di 24 mesi, il default
./svecchiamento-db.sh postgresql --sezioni rendicontazioni

# tutti i flussi acquisiti da piu' di 36 mesi
./svecchiamento-db.sh postgresql --sezioni rendicontazioni --retention-rendicontazioni 36

# solo le revisioni obsolete, anche recenti: bastano pochi mesi
./svecchiamento-db.sh postgresql --sezioni rendicontazioni --solo-obsoleti --retention-rendicontazioni 3

# solo i flussi mai riconciliati con un incasso
./svecchiamento-db.sh postgresql --sezioni rendicontazioni --solo-non-incassati

# solo le revisioni obsolete e non riconciliate: i due filtri valgono insieme
./svecchiamento-db.sh postgresql --sezioni rendicontazioni --solo-obsoleti --solo-non-incassati

# prima di tutto, quanti flussi cancellerebbe, senza modificare nulla
./svecchiamento-db.sh postgresql --sezioni rendicontazioni --solo-obsoleti --dry-run

# errore: il filtro vale solo se la sezione rendicontazioni e' tra quelle eseguite
./svecchiamento-db.sh postgresql --sezioni eventi --solo-obsoleti
```

Il riepilogo prima dell'esecuzione, e la testata dello script composto, riportano
i filtri attivi accanto alla retention:

```console
  sezione:  rendicontazioni              retention 36 mesi, solo obsoleti, solo non incassati
```

Come la retention, valgono solo se la sezione e' tra quelle eseguite. Nello
script di sezione sono parametri a 0, disattivi (`solo_obsoleti`,
`solo_non_incassati`), e il compositore sostituisce la riga con una a 1, con gli
stessi controlli della retention; su hsql, che non ha variabili, sono il primo
termine della condizione, `(0 = 0 OR ...)`, che diventa `(1 = 0 OR ...)`.

### Client e transazioni

Il client e' quello nativo del dialetto — `psql`, `sqlplus`, `mysql`, `sqlcmd`,
SqlTool su hsql — e non uno generico via JDBC: gli script usano i comandi del
client per i parametri e per i messaggi di avanzamento, che nessun client
generico esegue. Ciascuno e' invocato in modo da uscire con codice non nullo al
primo errore: `ON_ERROR_STOP` su psql, `-b` su sqlcmd,
`WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK` in testa allo script su sqlplus. Il
`ROLLBACK` e' necessario: l'uscita di sqlplus, per default, fa `COMMIT`, e un
errore a meta' sezione confermerebbe le `DELETE` gia' eseguite.

Ogni sezione e' una transazione a se': se una fallisce, quelle prima di essa sono
committate. Lo script lo dice a chiare lettere in caso di errore, e la via di
ripristino e' correggere la causa e rieseguire, perche' lo svecchiamento cancella
per data e non per stato, ed e' quindi ripetibile.

Su sqlserver le sezioni sono separate da `GO`: ciascuna dichiara le proprie
variabili, e due `DECLARE` della stessa variabile nello stesso batch sarebbero un
errore. Su hsql la transazione della sezione batch non viene aperta con
`START TRANSACTION`, che HSQLDB non accetta nella forma nuda.

### Cosa cancella, e quando non eseguirlo

Sui metadati Spring Batch non c'e' filtro sullo stato delle esecuzioni: e' una
scelta di quegli script, serve a bonificare le esecuzioni rimaste appese. Ne
segue che un job **in corso** la cui esecuzione e' anteriore alla soglia viene
cancellato e Spring Batch ne perde traccia: va eseguito a batch fermi.

Prima di eseguire, lo script chiede conferma indicando utente, host e database;
`-y` la salta, e senza terminale la conferma non e' possibile e lo script si
ferma, per non cancellare dati in un job che nessuno sta guardando.

## Copertura per dialetto

La presenza di un dialetto nell'elenco non implica che ogni patch esista per quel dialetto.
Nel solo `govpay`, le patch tracciate sono 17 per postgresql, oracle e mysql, 10 per sqlserver,
7 per hsql: i tre dialetti principali sono allineati, il divario e' su sqlserver e hsql.
Prima di considerare un dialetto supportato per una release va verificato che la patch di quella
release esista per tutti i dialetti dichiarati.

Il conteggio va fatto su `git ls-files` e non sul contenuto della directory: gli script preparati
per le consegne ai clienti non sono versionati e falserebbero il conto.
