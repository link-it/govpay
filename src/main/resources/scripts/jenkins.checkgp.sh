# Attesa dell'ambiente della testsuite prima dei test:
#   1. il core legacy su Tomcat risponde (sonda di govpay-api-backoffice v1);
#   2. tutti i container del compose della testsuite sono 'healthy', compresi
#      govpay-pendenze-api e govpay-pafornode-api che dalla 3.11 sostituiscono
#      API Pendenze e API PagoPA del core.
# Esce con 2 se una delle due attese va in timeout.

NOW=$(date +%s)
TIMEOUT=$((NOW+120))
PS=-1
OFF=0
while [ ! ${PS} -eq 1 ]
do
        NOW=$(date +%s)
        if [ ${NOW} -gt ${TIMEOUT} ]
        then
                echo "Timeout."
                break;
        fi
        sleep 1
        /usr/bin/curl --noproxy 127.0.0.1 -w "\n\nRETURNCODE:%{http_code}" http://127.0.0.1:8080/govpay-api-backoffice/rs/basic/v1/info >/tmp/sonda.log 2>&1
        PS=`grep "RETURNCODE:200" /tmp/sonda.log|wc -l`
done

if [ ${NOW} -gt ${TIMEOUT} ]
then
        exit 2
fi

# Container del compose: lo stato di salute lo da' l'healthcheck di ciascuno.
# 'docker compose up -d' attende gia' le dipendenze con condition
# service_healthy, ma non gli ultimi servizi di ogni ramo.
COMPOSE="$(dirname "$0")/jenkins.compose.sh"
DOCKER="${DOCKER_BIN:-sudo docker}"
ATTESA_COMPOSE="${ATTESA_COMPOSE:-600}"
TIMEOUT=$(( $(date +%s) + ATTESA_COMPOSE ))
while true
do
        NON_PRONTI=""
        for id in $(sh "${COMPOSE}" ps -a -q)
        do
                stato=$(${DOCKER} inspect --format '{{.Name}} {{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' "${id}")
                case "${stato}" in
                        *" healthy") ;;
                        *) NON_PRONTI="${NON_PRONTI} ${stato#/}" ;;
                esac
        done
        if [ -z "$(sh "${COMPOSE}" ps -a -q)" ]
        then
                NON_PRONTI="nessun container del compose della testsuite"
        fi
        [ -z "${NON_PRONTI}" ] && break
        if [ $(date +%s) -gt ${TIMEOUT} ]
        then
                echo "Timeout: container non pronti:${NON_PRONTI}"
                sh "${COMPOSE}" ps -a
                exit 2
        fi
        sleep 5
done
echo "Container del compose della testsuite pronti"
sh "${COMPOSE}" ps
exit 0
