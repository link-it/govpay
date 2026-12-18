@ignore
Feature: Aggiornamento dell'applicazione di test con l'API Backoffice v1

# Usa backofficeBaseurl, idA2A e gpAdminBasicAutenticationHeader del chiamante.
# govpay-pendenze-api legge l'anagrafica dal database senza cache: non serve
# il reset della cache del core.

Scenario:

Given url backofficeBaseurl
And path 'applicazioni', idA2A
And headers gpAdminBasicAutenticationHeader
And request applicazioneRequest
When method put
Then assert responseStatus == 200 || responseStatus == 201
