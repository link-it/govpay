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

Scenario Outline: Avviso personalizzato: <caso>

* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria, 'stampa'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/pdf'
And request <personalizzazione>
When method post
Then status 200
And match responseHeaders['Content-Type'][0] contains 'application/pdf'
And assert responseBytes.length > 1000

Examples:
| caso | personalizzazione |
| seconda lingua inglese | { linguaSecondaria: 'en', causaleTradotta: 'Annual fee' } |
| seconda lingua tedesca e informativa tradotta | { linguaSecondaria: 'de', causaleTradotta: 'Jahresgebuehr', informativaImporto: 'Importo comprensivo delle spese', informativaImportoTradotta: 'Betrag inklusive Kosten' } |
| informativa sull'importo personalizzata | { informativaImporto: 'Importo comprensivo delle spese di notifica' } |
| informativa sull'importo omessa | { informativaImporto: '' } |

Scenario Outline: Avviso personalizzato non valido: <caso>

* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* def informativaLunga = karate.repeat(256, function(){ return 'x' }).join('')

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria, 'stampa'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/pdf'
And request <personalizzazione>
When method post
Then status 400
And match response.detail == <dettaglio>

Examples:
| caso | personalizzazione | dettaglio |
| seconda lingua senza causale tradotta | { linguaSecondaria: 'en' } | "il parametro 'causaleTradotta' e' obbligatorio quando 'linguaSecondaria' e' specificato: un avviso bilingue senza causale tradotta non e' un documento valido." |
| causale tradotta vuota | { linguaSecondaria: 'fr', causaleTradotta: '' } | "il parametro 'causaleTradotta' e' obbligatorio quando 'linguaSecondaria' e' specificato: un avviso bilingue senza causale tradotta non e' un documento valido." |
| seconda lingua non ammessa | { linguaSecondaria: 'es', causaleTradotta: 'Tasa' } | 'Body della richiesta non leggibile.' |
| informativa troppo lunga | { informativaImporto: '#(informativaLunga)' } | 'informativaImporto: size must be between 0 and 255' |

Scenario Outline: Avviso di una posizione con opzioni <prima> e <seconda>

* def opzione = posizioneDebitoria.debitori[0].opzioniPagamento[0]
* copy alternativa = opzione
* set opzione.tipologia = '<prima>'
* set alternativa.tipologia = '<seconda>'
* set alternativa.pendenze[0].idPendenza = codDocumento + '-A'
* set alternativa.pendenze[0].importo = 50
* set alternativa.pendenze[0].voci[0].importo = 50
* if ('<prima>' == 'SOLUZIONE_UNICA_ENTRO') karate.set('opzione', '$.giorni', 5)
* if ('<seconda>' == 'SOLUZIONE_UNICA_OLTRE') karate.set('alternativa', '$.giorni', 5)
* set posizioneDebitoria.debitori[0].opzioniPagamento[1] = alternativa
* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria, 'stampa'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/pdf'
When method post
Then status <stato>
And match response == <risposta>

Examples:
| prima | seconda | stato | risposta |
| SOLUZIONE_UNICA_ENTRO | SOLUZIONE_UNICA_OLTRE | 200 | '#notnull' |
| SOLUZIONE_UNICA_RIDOTTO | SOLUZIONE_UNICA_SCONTATO | 200 | '#notnull' |
| SOLUZIONE_UNICA | SOLUZIONE_UNICA_RIDOTTO | 422 | { status: 422, title: '#string', instance: '#string', detail: '#regex .*la stampa è prevista solo per.*' } |
