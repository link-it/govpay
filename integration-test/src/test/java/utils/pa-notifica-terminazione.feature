Feature: Notifica terminazione RPT

# Dalla 3.11 la ricevuta arriva all'ente con PUT /ricevute/{idDominio}/{iuv}/{idRicevuta}
# (connettore REST v2), spedita dal job rtSendJob di govpay-notify-batch. Nella testsuite
# il batch parte solo a richiesta (scheduler interno spento, vedi docker/docker-compose.yml):
# a ogni tentativo si controlla se il mock dell'ente ha ricevuto la ricevuta e, se no, si
# avvia il batch (GET /run risponde 202, o 409 se e' gia' in esecuzione).
#
# Il corpo e' la Ricevuta della API Ente v2: rptNotificaTerminazione e rtNotificaTerminazione
# sono i JSON di RPT e RT (rpt.json e rt.json).

Background:

* def attendiRicevuta =
"""
function(urlNotifica) {
  var Thread = Java.type('java.lang.Thread');
  for (var i = 0; i < 30; i++) {
    if (karate.http(urlNotifica).get().status == 200) return true;
    try {
      karate.http(govpay_notify_batch_url + '/run').get();
    } catch (e) {
      karate.log('avvio di govpay-notify-batch non riuscito:', e);
    }
    Thread.sleep(2000);
  }
  return false;
}
"""

Scenario:

* def urlNotifica = ente_api_url + '/notificaTerminazione/' + idDominio + '/' + iuv + '/' + ccp
* assert attendiRicevuta(urlNotifica)

Given url ente_api_url
And path 'notificaTerminazione', idDominio, iuv, ccp
When method get
Then status 200

* def notificaTerminazione = response
* def rptNotificaTerminazione = response.rpt.json
* def rtNotificaTerminazione = response.rt.json
