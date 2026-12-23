@ignore
Feature: Crea un intermediario se non esiste gia' (console-api v2)

Background:

* callonce read('classpath:utils/common-utils.feature')
* def basicAutenticationHeader = getBasicAuthenticationHeader( { username: govpay_backoffice_user, password: govpay_backoffice_password } )
* def consoleBaseurl = getGovPayApiBaseUrl({api: 'backoffice', versione: 'v2', autenticazione: 'basic'})

# Il principal dell'intermediario di prova non deve essere 'ndpsym', quello
# dell'intermediario dell'anagrafica di test: govpay-pafornode-api autentica il
# simulatore sul canale Nodo cercando l'intermediario per principal, e con due
# intermediari 'ndpsym' rifiuta tutte le chiamate con 401.

Scenario:

Given url consoleBaseurl
And path 'intermediari'
And headers basicAutenticationHeader
And request { idIntermediario: '#(idIntermediario)', denominazione: 'Intermediario di prova v2', principalPagoPa: 'gp-prova-v2', abilitato: true }
When method post
Then assert responseStatus == 201 || responseStatus == 409
