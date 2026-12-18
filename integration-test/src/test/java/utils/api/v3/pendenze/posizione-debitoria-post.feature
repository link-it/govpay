@ignore
Feature: Creazione di una posizione debitoria con l'API Pendenze v3

# Variabili attese dal chiamante:
# - pendenzeV3Baseurl: URL base della v3 (getGovPayApiBaseUrl con versione 'v3')
# - idA2A, idA2ABasicAutenticationHeader: applicazione e credenziali
# - posizioneDebitoria: corpo della richiesta (NuovaPosizioneDebitoria)
# Restituisce response (la posizione creata) e idPosizioneDebitoria.

Scenario: Creazione della posizione debitoria

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 201

* def idPosizioneDebitoria = response.idPosizioneDebitoria
