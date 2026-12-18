Feature: Stato del servizio

Background:

* callonce read('classpath:utils/common-utils.feature')
* callonce read('classpath:configurazione/v1/anagrafica.feature')
* def pendenzeV3Baseurl = getGovPayApiBaseUrl({api: 'pendenze', versione: 'v3', autenticazione: 'basic'})

Scenario: Servizio operativo, senza autenticazione

Given url pendenzeV3Baseurl
And path '/status'
When method get
Then status 200
And match response contains { status: 200 }

Scenario: Metodo non ammesso

Given url pendenzeV3Baseurl
And path '/status'
And headers idA2ABasicAutenticationHeader
And request {}
When method post
Then status 405
