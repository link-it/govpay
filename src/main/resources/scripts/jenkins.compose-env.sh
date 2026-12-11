#!/bin/bash
# Genera il .env del docker compose della testsuite di integrazione
# (integration-test/docker/docker-compose.yml) dal file unico delle versioni
# dei componenti, src/main/resources/db/release-components.env.
#
# Il compose non ha immagini di default: le prende solo da questo .env. Cosi'
# ogni run prova esattamente i componenti del file delle versioni, e il .env,
# archiviato dalla pipeline, registra quali (con la versione e il commit del
# core).
#
# Conversione delle versioni in immagini, la stessa di collect-release-sql.sh:
#
#   <tag>          -> linkitaly/govpay-<nome>:<tag>        (rilascio)
#   image:<tag>    -> linkitaly/govpay-<nome>-dev:<tag>    (sviluppo)
#   image:<rif>    -> <rif>, se contiene una '/'           (riferimento completo)
#   branch:<nome>  -> errore: un branch non ha un'immagine
#   (vuoto)        -> errore: il componente e' nel compose
#
# Una versione si sovrascrive da ambiente senza toccare il file, per esempio:
#
#   GOVPAY_NOTIFY_BATCH_VERSION=image:2.1.1-SNAPSHOT sh jenkins.compose-env.sh
#
# Opzioni:
#   --components <f>  file delle versioni (default: quello del repository)
#   --out <f>         .env da scrivere (default: integration-test/docker/.env)
#   --verifica        controlla sul registry che ogni immagine esista
#                     (docker manifest inspect); su Jenkins DOCKER_BIN="sudo docker"
#
# Impostazioni dell'ambiente riportate nel .env, se definite al momento della
# generazione: GOVPAY_JDBC_DIR, GOVPAY_LOG_DIR, COMPOSE_PROJECT_NAME,
# CONTAINER_PREFIX. Servono perche' sugli agenti il compose gira con
# "sudo docker compose", e sudo non passa l'ambiente: il .env invece il compose
# lo legge sempre.
#
# Uscita diversa da 0 se una versione manca o non e' convertibile, o se con
# --verifica un'immagine non esiste: il compose non deve partire con
# componenti diversi da quelli dichiarati.

set -u

BASEDIR="$(cd "$(dirname "$0")/../../../.." && pwd)"
COMPONENTS_ENV="${BASEDIR}/src/main/resources/db/release-components.env"
OUT="${BASEDIR}/integration-test/docker/.env"
VERIFICA=false
DOCKER="${DOCKER_BIN:-docker}"
DOCKER_PREFIX="${DOCKER_DEV_PREFIX:-linkitaly}"

errore() { echo "ERRORE: $*" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --components) COMPONENTS_ENV="${2:-}"; shift 2 ;;
    --out)        OUT="${2:-}"; shift 2 ;;
    --verifica)   VERIFICA=true; shift ;;
    -h|--help)    sed -n '2,38p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *)            errore "opzione sconosciuta: $1" ;;
  esac
done

[[ -f "${COMPONENTS_ENV}" ]] || errore "file delle versioni non trovato: ${COMPONENTS_ENV}"
# shellcheck source=/dev/null
source "${COMPONENTS_ENV}"

# nome del componente (repository govpay-<nome>) : variabile della versione :
# variabile dell'immagine nel compose
COMPOSE=(
  "gde-api:GOVPAY_GDE_API_VERSION:GDE_IMAGE"
  "aca-batch:GOVPAY_ACA_BATCH_VERSION:ACA_IMAGE"
  "fdr-batch:GOVPAY_FDR_BATCH_VERSION:FDR_IMAGE"
  "rt-batch:GOVPAY_RT_BATCH_VERSION:RT_IMAGE"
  "notify-batch:GOVPAY_NOTIFY_BATCH_VERSION:NOTIFY_IMAGE"
  "iban-batch:GOVPAY_IBAN_BATCH_VERSION:IBAN_IMAGE"
  "maggioli-jppa:GOVPAY_MAGGIOLI_JPPA_VERSION:JPPA_IMAGE"
  "pendenze-api:GOVPAY_PENDENZE_API_VERSION:PENDENZE_IMAGE"
  "pafornode-api:GOVPAY_PAFORNODE_API_VERSION:PAFORNODE_IMAGE"
  "stampe-api:GOVPAY_STAMPE_API_VERSION:STAMPE_IMAGE"
  "portal-api:GOVPAY_PORTAL_API_VERSION:PORTAL_IMAGE"
  "portal:GOVPAY_PORTAL_VERSION:PORTAL_FE_IMAGE"
  "console-api:GOVPAY_CONSOLE_API_VERSION:CONSOLE_IMAGE"
  "console:GOVPAY_CONSOLE_VERSION:CONSOLE_FE_IMAGE"
)

# Componenti del file delle versioni che non girano nel compose: solo
# registrati nel .env, per completezza del registro del run.
SOLO_SQL=(
  "tracciati-batch:GOVPAY_TRACCIATI_BATCH_VERSION"
)

# Impostazioni dell'ambiente da riportare nel .env, se definite
AMBIENTE=(GOVPAY_JDBC_DIR GOVPAY_LOG_DIR COMPOSE_PROJECT_NAME CONTAINER_PREFIX)

immagine() {
  local nome="$1" ver="$2" var="$3"
  case "${ver}" in
    "")        errore "${var} non valorizzata: ${nome} e' nel compose della testsuite" ;;
    branch:*)  errore "${var}=${ver}: un branch non ha un'immagine docker, indicare image:<tag> o il tag di un rilascio" ;;
    image:*/*) echo "${ver#image:}" ;;
    image:*)   echo "${DOCKER_PREFIX}/govpay-${nome}-dev:${ver#image:}" ;;
    *)         echo "${DOCKER_PREFIX}/govpay-${nome}:${ver}" ;;
  esac
}

CORE_VERSION="${GOVPAY_CORE_VERSION:-$(sed '/<parent>/,/<\/parent>/d' "${BASEDIR}/pom.xml" | sed -n 's:.*<version>\(.*\)</version>.*:\1:p' | head -1)}"
CORE_COMMIT="$(git -C "${BASEDIR}" rev-parse --short HEAD 2>/dev/null || echo sconosciuto)"

RIGHE=()
MANCANTI=()
for c in "${COMPOSE[@]}"; do
  IFS=: read -r nome var varimg <<< "${c}"
  ver="${!var:-}"
  img="$(immagine "${nome}" "${ver}" "${var}")" || exit 1
  RIGHE+=("${varimg}=${img}")
  printf '  %-14s %-34s %s\n' "${nome}" "${ver}" "${img}"
  if ${VERIFICA} && ! ${DOCKER} manifest inspect "${img}" >/dev/null 2>&1; then
    MANCANTI+=("${img}")
  fi
done

if [[ ${#MANCANTI[@]} -gt 0 ]]; then
  for m in "${MANCANTI[@]}"; do echo "ERRORE: immagine non trovata sul registry: ${m}" >&2; done
  exit 1
fi

mkdir -p "$(dirname "${OUT}")"
{
  echo "# Generato da src/main/resources/scripts/jenkins.compose-env.sh: NON modificare."
  echo "# Le versioni si cambiano in src/main/resources/db/release-components.env."
  echo "#"
  echo "# core:       ${CORE_VERSION} (commit ${CORE_COMMIT})"
  echo "# generato:   $(date '+%Y-%m-%d %H:%M:%S %z')"
  echo "# componenti:"
  for c in "${COMPOSE[@]}"; do
    IFS=: read -r nome var _ <<< "${c}"
    echo "#   govpay-${nome} ${!var}"
  done
  for c in "${SOLO_SQL[@]}"; do
    IFS=: read -r nome var <<< "${c}"
    echo "#   govpay-${nome} ${!var:-} (solo SQL, non nel compose)"
  done
  echo
  printf '%s\n' "${RIGHE[@]}"
  for v in "${AMBIENTE[@]}"; do
    [[ -n "${!v:-}" ]] && echo "${v}=${!v}"
  done
} > "${OUT}"

echo "Scritto ${OUT}"
