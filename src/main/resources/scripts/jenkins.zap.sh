#!/bin/bash
# Analisi di sicurezza dei frontend con OWASP ZAP: il cruscotto nuovo e il
# portale di pagamento. Il cruscotto attuale (war su Tomcat) e' in dismissione
# e non viene piu' analizzato.
#
# Scansione passiva e attiva: ZAP percorre l'applicazione, giudica cio' che
# vede e poi la attacca (injection, XSS, path traversal, ...). La pipeline la
# fa girare dopo i test e l'accessibilita', sull'ambiente che smonta subito
# dopo: i dati che l'attacco altera non servono piu' a nessuno. Per lo stesso
# motivo lo script non va lanciato su un ambiente che si vuole conservare.
#
# Ogni bersaglio ha il suo piano (Automation Framework) accanto a questo script:
# ambito, importazione della specifica OpenAPI, spider, scansione attiva,
# report.
#
# Il cruscotto viene analizzato da autenticato. Le credenziali arrivano
# dall'ambiente (GOVPAY_CONSOLE_USR / GOVPAY_CONSOLE_PSW, la stessa credenziale
# Jenkins dello stage di accessibilita') e raggiungono ZAP in un file di
# ambiente temporaneo, letto da docker e cancellato a fine esecuzione: non
# compaiono ne' nella riga di comando ne' nel log, che il Jenkinsfile produce
# con 'sh -x'. Senza credenziali il cruscotto viene analizzato lo stesso, ma
# ZAP vede solo la pagina di login: lo script lo dice nel log e nell'indice.
#
# L'immagine e' quella ufficiale: le vecchie owasp/zap2docker-* sono ritirate.
# Rete dell'host perche' i bersagli stanno su localhost; di conseguenza la porta
# del proxy di ZAP va spostata, altrimenti sbatte contro il Tomcat sull'8080.
#
# Uso: jenkins.zap.sh [bersaglio ...]
# Senza argomenti scansiona tutti i bersagli, come nella pipeline. In locale si
# possono indicare solo quelli da riprovare (console-nuova, portale): i report
# degli altri restano in target/zap.

ZAP_IMAGE="${ZAP_IMAGE:-ghcr.io/zaproxy/zaproxy:stable}"
ZAP_PORT="${ZAP_PORT:-18090}"
# Su Jenkins docker si invoca con sudo; in locale, per provare lo script,
# basta DOCKER_BIN=docker.
DOCKER_BIN="${DOCKER_BIN:-sudo docker}"
URL_CONSOLE_NUOVA="${URL_CONSOLE_NUOVA:-http://localhost:10012}"

OUT="$(pwd)/target/zap"
PIANI="$(pwd)/src/main/resources/scripts/zap"
TUTTI="console-nuova portale"
BERSAGLI="${*:-${TUTTI}}"

# Un nome sbagliato va fermato prima di cancellare i report esistenti.
for n in ${BERSAGLI}; do
  if [ ! -f "${PIANI}/${n}.yaml" ]; then
    echo "Bersaglio sconosciuto: ${n}. Disponibili: ${TUTTI}." >&2
    exit 2
  fi
done

mkdir -p "${OUT}"
for n in ${BERSAGLI}; do
  rm -f "${OUT}/${n}".*
done
# ZAP gira come utente non root nel container e scrive in /zap/wrk.
chmod 777 "${OUT}"

# File temporanei con le credenziali: directory leggibile solo dall'utente,
# cancellata in ogni caso all'uscita.
SEGRETI="$(mktemp -d)"
chmod 700 "${SEGRETI}"
trap 'rm -rf "${SEGRETI}"' EXIT

# Prepara l'header Basic per il cruscotto e verifica che le credenziali
# funzionino. Esito in AUTH_CONSOLE: "si", "no" (credenziali assenti) o
# "rifiutata" (l'API non le accetta). La traccia di 'sh -x' resta spenta per
# tutta la funzione, cosi' i valori non finiscono nel log.
prepara_credenziali_console() {
  { set +x; } 2>/dev/null
  AUTH_CONSOLE="no"
  if [ -n "${GOVPAY_CONSOLE_USR:-}" ] && [ -n "${GOVPAY_CONSOLE_PSW:-}" ]; then
    basic="$(printf '%s:%s' "${GOVPAY_CONSOLE_USR}" "${GOVPAY_CONSOLE_PSW}" | base64 -w0)"
    # ZAP aggiunge l'header a tutte le richieste verso l'host indicato, browser
    # dello spiderClient compreso. Il confronto e' sul solo nome host, senza porta.
    printf 'ZAP_AUTH_HEADER_VALUE=Basic %s\nZAP_AUTH_HEADER_SITE=localhost\n' "${basic}" > "${SEGRETI}/console-nuova.env"
    printf 'Authorization: Basic %s\n' "${basic}" > "${SEGRETI}/console-nuova.header"
    codice="$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 \
      -H "@${SEGRETI}/console-nuova.header" "${URL_CONSOLE_NUOVA}/govpay-console-api/profilo")"
    if [ "${codice}" = "200" ]; then
      AUTH_CONSOLE="si"
    else
      AUTH_CONSOLE="rifiutata"
      echo "ATTENZIONE: GET ${URL_CONSOLE_NUOVA}/govpay-console-api/profilo con le credenziali GOVPAY_CONSOLE risponde ${codice}: la console verra' analizzata come visitatore non autenticato." >&2
      rm -f "${SEGRETI}/console-nuova.env"
    fi
  else
    echo "ATTENZIONE: GOVPAY_CONSOLE_USR / GOVPAY_CONSOLE_PSW non valorizzate: la console verra' analizzata come visitatore non autenticato." >&2
  fi
  echo "   autenticazione sulla console: ${AUTH_CONSOLE}"
  case "${TRACCIA}" in *x*) set -x ;; esac
}
TRACCIA="$-"

scansiona() {
  nome="$1"
  limite="$2"
  echo "== ZAP su ${nome} (limite ${limite} secondi)"

  # Il file di ambiente esiste solo per il cruscotto, e solo con credenziali
  # valide: il portale non riceve mai l'header.
  ambiente=""
  [ -f "${SEGRETI}/${nome}.env" ] && ambiente="--env-file ${SEGRETI}/${nome}.env"

  # Il timeout e il nome fisso vengono da una prova sul campo: il container non
  # sempre esce da solo dopo aver scritto i report, e uno scarto per nome e'
  # deterministico, a differenza di "quale container e' rimasto appeso".
  ${DOCKER_BIN} rm -f "zap-${nome}" >/dev/null 2>&1
  timeout --kill-after=60 "${limite}" ${DOCKER_BIN} run --rm --name "zap-${nome}" --network host \
    ${ambiente} \
    -v "${OUT}:/zap/wrk/:rw" \
    -v "${PIANI}:/zap/conf/:ro" \
    "${ZAP_IMAGE}" zap.sh -cmd -port "${ZAP_PORT}" -autorun "/zap/conf/${nome}.yaml"
  esito=$?
  ${DOCKER_BIN} rm -f "zap-${nome}" >/dev/null 2>&1
  echo "   esito ZAP su ${nome}: ${esito}"
}

AUTH_CONSOLE="-"
for n in ${BERSAGLI}; do
  case "${n}" in
    # Limiti: la somma delle durate massime dei job del piano, piu' margine
    # per l'avvio di ZAP, l'importazione OpenAPI e i report.
    console-nuova)
      prepara_credenziali_console
      scansiona "${n}" 2700 ;;
    portale)
      scansiona "${n}" 2100 ;;
  esac
done

# Indice per publishHTML: i report sono file separati.
{
  echo "<!doctype html><meta charset='utf-8'><title>ZAP - GovPay ${PROJECT_VERSION}</title>"
  echo "<h1>OWASP ZAP - GovPay ${PROJECT_VERSION}</h1>"
  echo "<p>Scansione passiva e attiva. Cruscotto analizzato da autenticato: ${AUTH_CONSOLE}.</p><ul>"
  for n in ${TUTTI}; do
    [ -f "${OUT}/${n}.html" ] && echo "<li><a href='${n}.html'>${n}</a></li>"
  done
  echo "</ul>"
} > "${OUT}/index.html"

# Senza questo controllo lo stage resterebbe verde anche se nessuna scansione
# fosse andata a termine: l'uscita a zero di un ciclo che non ha prodotto nulla
# e' indistinguibile da un successo, ed e' il modo in cui un'analisi smette di
# essere eseguita senza che nessuno se ne accorga.
richiesti=0
prodotti=0
for n in ${BERSAGLI}; do
  richiesti=$((richiesti + 1))
  [ -f "${OUT}/${n}.json" ] && prodotti=$((prodotti + 1))
done
echo "== report prodotti: ${prodotti} su ${richiesti}"
if [ "${prodotti}" -eq 0 ]; then
  echo "Nessuna scansione ZAP completata: controllare che i bersagli (${BERSAGLI}) siano raggiungibili e che l'immagine ${ZAP_IMAGE} sia disponibile." >&2
  exit 1
fi

exit 0
