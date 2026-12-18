Feature: Autenticazione e autorizzazione sulle posizioni debitorie

Background:

* callonce read('classpath:utils/common-utils.feature')
* callonce read('classpath:configurazione/v1/anagrafica_estesa.feature')

* def pendenzeV3Baseurl = getGovPayApiBaseUrl({api: 'pendenze', versione: 'v3', autenticazione: 'basic'})
* def codDocumento = 'V3-' + getCurrentTimeMillis()
* def identificativoDebitore = 'RSSMRA30A01H501I'
* def posizioneDebitoria = read('../msg/posizione-unica.json')

# applicazione IDA2A01 come configurata dall'anagrafica di test: gli scenari
# @modifica-anagrafica la cambiano con l'API Backoffice v1 e la ripristinano
* def applicazione = read('classpath:configurazione/v1/msg/applicazione.json')

Scenario: Richiesta senza credenziali

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And request posizioneDebitoria
When method post
Then status 401
And match response contains { status: 401, title: 'Unauthorized', detail: 'Autenticazione mancante o non valida.' }

Scenario: Password errata

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers getBasicAuthenticationHeader( { username: idA2A, password: 'PasswordErrata1!' } )
And request posizioneDebitoria
When method post
Then status 401

Scenario: Posizione a nome di un'altra applicazione

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2A2BasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 403
And match response contains { status: 403, title: 'Forbidden' }
And match response.detail == "l'applicazione autenticata [" + idA2A2 + "] non corrisponde a idA2A [" + idA2A + "]"

Scenario: Lettura di una posizione di un'altra applicazione

* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria
And headers idA2A2BasicAutenticationHeader
When method get
Then status 403
And match response.detail == "l'applicazione autenticata [" + idA2A2 + "] non corrisponde a idA2A [" + idA2A + "]"

Scenario: Applicazione inesistente

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', 'APP_INESISTENTE'
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 403

@modifica-anagrafica
Scenario: Applicazione senza l'API Pendenze

* copy senzaApi = applicazione
* set senzaApi.apiPendenze = false
* call read('applicazione-aggiorna.feature') { applicazioneRequest: '#(senzaApi)' }

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 403
And match response.detail == "l'applicazione '" + idA2A + "' non dispone del diritto di scrittura sul servizio 'API Pendenze'."

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And param idDebitore = identificativoDebitore
And headers idA2ABasicAutenticationHeader
When method get
Then status 403
And match response.detail == "l'applicazione '" + idA2A + "' non dispone del diritto di lettura sul servizio 'API Pendenze'."

* call read('applicazione-aggiorna.feature') { applicazioneRequest: '#(applicazione)' }

@modifica-anagrafica
Scenario: Applicazione non autorizzata al dominio

* copy altroDominio = applicazione
* set altroDominio.domini = [ '#(idDominio_2)' ]
* call read('applicazione-aggiorna.feature') { applicazioneRequest: '#(altroDominio)' }

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 403
And match response.detail contains "non e' autorizzata al dominio"

* call read('applicazione-aggiorna.feature') { applicazioneRequest: '#(applicazione)' }

@modifica-anagrafica
Scenario: Applicazione non autorizzata al tipo pendenza

* copy altroTipo = applicazione
* set altroTipo.tipiPendenza = [ '#(codLibero)' ]
* call read('applicazione-aggiorna.feature') { applicazioneRequest: '#(altroTipo)' }

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 403
And match response.detail contains "non e' autorizzata alla gestione del tipo pendenza"

* call read('applicazione-aggiorna.feature') { applicazioneRequest: '#(applicazione)' }

@modifica-anagrafica
Scenario: Applicazione disabilitata

* copy disabilitata = applicazione
* set disabilitata.abilitato = false
* call read('applicazione-aggiorna.feature') { applicazioneRequest: '#(disabilitata)' }

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 401

* call read('applicazione-aggiorna.feature') { applicazioneRequest: '#(applicazione)' }
