Feature: Avviso di pagamento e ricevuta di una pendenza

Background:

* callonce read('classpath:utils/common-utils.feature')
* callonce read('classpath:configurazione/v1/anagrafica.feature')

* def pendenzeV3Baseurl = getGovPayApiBaseUrl({api: 'pendenze', versione: 'v3', autenticazione: 'basic'})
* def codDocumento = 'V3-' + getCurrentTimeMillis()
* def identificativoDebitore = 'RSSMRA30A01H501I'
* def posizioneDebitoria = read('../../posizioni-debitorie/msg/posizione-unica.json')
* def creata = callonce read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* def idPendenza = creata.response.debitori[0].opzioniPagamento[0].pendenze[0].idPendenza

Scenario: Avviso PDF della pendenza

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza, 'stampa'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/pdf'
When method post
Then status 200
And match responseHeaders['Content-Type'][0] contains 'application/pdf'
And assert responseBytes.length > 1000

Scenario: Accept non compatibile con il PDF

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza, 'stampa'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/json'
When method post
Then status 406

Scenario: Avviso di una pendenza inesistente

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, 'PENDENZA_INESISTENTE', 'stampa'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/pdf'
When method post
Then status 404

Scenario: Ricevuta di una pendenza non pagata

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza, 'ricevute', 'IUR_INESISTENTE', 'stampa'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/pdf'
When method get
Then status 404

Scenario: Avviso della pendenza in seconda lingua

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza, 'stampa'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/pdf'
And request { linguaSecondaria: 'sl', causaleTradotta: 'Letna pristojbina', informativaImporto: 'Importo comprensivo delle spese' }
When method post
Then status 200
And match responseHeaders['Content-Type'][0] contains 'application/pdf'
And assert responseBytes.length > 1000

Scenario: Avviso della pendenza in seconda lingua senza causale tradotta

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza, 'stampa'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/pdf'
And request { linguaSecondaria: 'en' }
When method post
Then status 400
And match response.detail == "il parametro 'causaleTradotta' e' obbligatorio quando 'linguaSecondaria' e' specificato: un avviso bilingue senza causale tradotta non e' un documento valido."
