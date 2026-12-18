Feature: Avviso di pagamento della posizione debitoria

Background:

* callonce read('classpath:utils/common-utils.feature')
* callonce read('classpath:configurazione/v1/anagrafica.feature')

* def pendenzeV3Baseurl = getGovPayApiBaseUrl({api: 'pendenze', versione: 'v3', autenticazione: 'basic'})
* def codDocumento = 'V3-' + getCurrentTimeMillis()
* def identificativoDebitore = 'RSSMRA30A01H501I'
* def posizioneDebitoria = read('../msg/posizione-unica.json')

Scenario: Avviso PDF della posizione

* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria, 'stampa'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/pdf'
When method post
Then status 200
And match responseHeaders['Content-Type'][0] contains 'application/pdf'
And match responseHeaders['Content-Disposition'][0] contains creata.idPosizioneDebitoria + '.pdf'
And match responseBytes == '#notnull'
And assert responseBytes.length > 1000

Scenario: Avviso PDF di una posizione in soluzione unica o piano rateale

* def posizioneDebitoria = read('../msg/posizione-unica-o-rateale.json')
* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria, 'stampa'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/pdf'
When method post
Then status 200
And match responseHeaders['Content-Type'][0] contains 'application/pdf'

Scenario: Posizione con piu' debitori: il debitore va indicato

* copy coobbligato = posizioneDebitoria.debitori[0]
* set coobbligato.soggetto = { tipo: 'F', identificativo: 'VRDGPP80A01H501U', anagrafica: 'Giuseppe Verdi' }
* set coobbligato.opzioniPagamento[0].pendenze[0].idPendenza = codDocumento + '-D2'
* set posizioneDebitoria.debitori[1] = coobbligato
* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria, 'stampa'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/pdf'
When method post
Then status 400
And match response.detail == "la posizione debitoria ha 2 debitori: 'idDebitore' e' obbligatorio"

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria, 'stampa'
And param idDebitore = 'VRDGPP80A01H501U'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/pdf'
When method post
Then status 200
And match responseHeaders['Content-Type'][0] contains 'application/pdf'

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria, 'stampa'
And param idDebitore = 'DEBITOREASSENTE'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/pdf'
When method post
Then status 404

Scenario: Posizione non ancora pubblicata

* def dataPubblicazione = java.time.LocalDate.now().plusDays(3)
* set posizioneDebitoria.dataPubblicazione = dataPubblicazione.toString()
* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* def dataAttesa = dataPubblicazione.format(java.time.format.DateTimeFormatter.ofPattern('dd/MM/yyyy'))

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria, 'stampa'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/pdf'
When method post
Then status 422
And match response.detail contains 'non è ancora pubblicata: la pubblicazione è prevista il ' + dataAttesa

Scenario: Accept non compatibile con il PDF

* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria, 'stampa'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/json'
When method post
Then status 406

Scenario: Posizione inesistente

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, 'POSIZIONE_INESISTENTE', 'stampa'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/pdf'
When method post
Then status 404
