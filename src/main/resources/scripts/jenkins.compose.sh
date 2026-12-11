#!/bin/bash
# docker compose della testsuite di integrazione sull'agente Jenkins.
#
# Unico punto da cui la pipeline usa il compose del repository,
# integration-test/docker/docker-compose.yml:
#
#   jenkins.compose.sh env        genera il .env dal file delle versioni
#                                 (jenkins.compose-env.sh --verifica) e ne
#                                 lascia una copia in target/diagnostica per
#                                 l'archiviazione: e' il registro dei
#                                 componenti provati dal run
#   jenkins.compose.sh <comando>  docker compose <comando> sul compose della
#                                 testsuite (pull, up -d, down -v, ps, ...);
#                                 se il .env manca lo genera, senza verifica
#
# Impostazioni dell'agente, sovrascrivibili da ambiente:
#   DOCKER_BIN       comando docker (default "sudo docker": l'utente jenkins
#                    non e' nel gruppo docker)
#   GOVPAY_JDBC_DIR  directory dei driver JDBC montata nei componenti (default
#                    /etc/govpay/docker/${PROJECT_VERSION}/jdbc-drivers, la
#                    stessa del compose che stava sull'agente)
#
# Le impostazioni passano al compose attraverso il .env, perche' sudo non
# passa l'ambiente.

BASEDIR="$(cd "$(dirname "$0")/../../../.." && pwd)"
COMPOSE_DIR="${BASEDIR}/integration-test/docker"
COMPOSE_FILE="${COMPOSE_DIR}/docker-compose.yml"
ENV_FILE="${COMPOSE_DIR}/.env"

export DOCKER_BIN="${DOCKER_BIN:-sudo docker}"
if [ -z "${GOVPAY_JDBC_DIR:-}" ] && [ -n "${PROJECT_VERSION:-}" ]; then
  export GOVPAY_JDBC_DIR="/etc/govpay/docker/${PROJECT_VERSION}/jdbc-drivers"
fi

genera_env() {
  bash "${BASEDIR}/src/main/resources/scripts/jenkins.compose-env.sh" --out "${ENV_FILE}" "$@"
}

if [ "${1:-}" = "env" ]; then
  genera_env --verifica || exit 1
  if [ -n "${GOVPAY_JDBC_DIR:-}" ] && ! ls "${GOVPAY_JDBC_DIR}"/*.jar >/dev/null 2>&1; then
    echo "ATTENZIONE: nessun driver JDBC in ${GOVPAY_JDBC_DIR}: i componenti non potranno collegarsi al database" >&2
  fi
  mkdir -p "${BASEDIR}/target/diagnostica"
  cp "${ENV_FILE}" "${BASEDIR}/target/diagnostica/testsuite-componenti.env"
  exit 0
fi

if [ ! -f "${ENV_FILE}" ]; then
  genera_env >/dev/null || exit 1
fi

# shellcheck disable=SC2086
exec ${DOCKER_BIN} compose -f "${COMPOSE_FILE}" "$@"
