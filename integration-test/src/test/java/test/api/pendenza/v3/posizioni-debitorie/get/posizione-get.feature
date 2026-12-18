Feature: Lettura e ricerca delle posizioni debitorie

Background:

* callonce read('classpath:utils/common-utils.feature')
* callonce read('classpath:configurazione/v1/anagrafica.feature')

* def pendenzeV3Baseurl = getGovPayApiBaseUrl({api: 'pendenze', versione: 'v3', autenticazione: 'basic'})

# tre posizioni dello stesso debitore, creato apposta per la feature, cosi' la
# ricerca per debitore restituisce solo queste
* def creaPosizioni =
"""
function() {
	var id = 'T' + getCurrentTimeMillis();
	var create = [];
	karate.set('identificativoDebitore', id);
	for (var i = 1; i <= 3; i++) {
		karate.set('codDocumento', id + '-' + i);
		var esito = karate.call('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature', { posizioneDebitoria: karate.read('../msg/posizione-unica.json') });
		create.push(esito.idPosizioneDebitoria);
	}
	return { identificativoDebitore: id, posizioni: create };
}
"""
* def setup = callonce creaPosizioni
* def identificativoDebitore = setup.identificativoDebitore
* def posizioni = setup.posizioni
* def indice = { idA2A: '#(idA2A)', idPosizioneDebitoria: '#string', idDominio: '#(idDominio)', descrizione: '#string', idUnitaOperativa: '##string', dataPubblicazione: '##string' }

Scenario: Lettura di una posizione inesistente

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, 'POSIZIONE_INESISTENTE'
And headers idA2ABasicAutenticationHeader
When method get
Then status 404
And match response == { status: 404, title: 'Not Found', detail: '#string', instance: '#string' }
And match response.detail == 'nessuna posizione debitoria con idPosizioneDebitoria [POSIZIONE_INESISTENTE] per idA2A [' + idA2A + ']'

Scenario: Ricerca per debitore con conteggio dei risultati

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And param idDebitore = identificativoDebitore
And param total = true
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response == { results: '#[3] indice', pagination: { offset: 0, limit: 25, hasNextPage: false, totalResults: 3, totalPages: 1 } }
And match response.results[*].idPosizioneDebitoria contains only posizioni

Scenario: Ricerca per debitore paginata a offset e ordinata

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And params { idDebitore: '#(identificativoDebitore)', limit: 2, sort: 'idPosizioneDebitoria:asc' }
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.pagination == { offset: 0, limit: 2, hasNextPage: true }
And match response.results[*].idPosizioneDebitoria == [ '#(posizioni[0])', '#(posizioni[1])' ]

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And params { idDebitore: '#(identificativoDebitore)', limit: 2, offset: 2, sort: 'idPosizioneDebitoria:asc' }
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.pagination == { offset: 2, limit: 2, hasNextPage: false }
And match response.results[*].idPosizioneDebitoria == [ '#(posizioni[2])' ]

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And params { idDebitore: '#(identificativoDebitore)', sort: 'idPosizioneDebitoria:desc' }
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.results[*].idPosizioneDebitoria == [ '#(posizioni[2])', '#(posizioni[1])', '#(posizioni[0])' ]

Scenario: Selezione dei campi restituiti

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And params { idDebitore: '#(identificativoDebitore)', fields: 'idPosizioneDebitoria,descrizione' }
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match each response.results == { idPosizioneDebitoria: '#string', descrizione: '#string' }

Scenario: Ricerca per un debitore senza posizioni

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And param idDebitore = 'NESSUNAPOSIZIONE'
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.results == []
And match response.pagination.hasNextPage == false

Scenario Outline: Parametri di ricerca non validi: <caso>

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And params <parametri>
And headers idA2ABasicAutenticationHeader
When method get
Then status 400
And match response.detail contains <dettaglio>

Examples:
| caso | parametri | dettaglio |
| debitore assente | { limit: 10 } | "Parametro obbligatorio mancante: 'idDebitore'." |
| limit oltre 200 | { idDebitore: 'RSSMRA30A01H501I', limit: 201 } | 'limit: must be less than or equal to 200' |
| offset negativo | { idDebitore: 'RSSMRA30A01H501I', offset: -1 } | 'offset: must be greater than or equal to 0' |
| ordinamento malformato | { idDebitore: 'RSSMRA30A01H501I', sort: 'idPosizioneDebitoria' } | 'criterio di ordinamento [idPosizioneDebitoria] malformato' |
| cursore e offset insieme | { idDebitore: 'RSSMRA30A01H501I', cursor: '', offset: 0 } | "parametri 'offset' e 'cursor' mutuamente esclusivi" |
| cursore e ordinamento insieme | { idDebitore: 'RSSMRA30A01H501I', cursor: '', sort: 'dataCreazione:asc' } | "non specificare 'sort'" |
| cursore e conteggio insieme | { idDebitore: 'RSSMRA30A01H501I', cursor: '', total: true } | "'total=true' non e' compatibile" |
| cursore malformato | { idDebitore: 'RSSMRA30A01H501I', cursor: 'abc' } | 'cursore malformato' |

@bug @pendenze-api-58
Scenario: Ricerca per debitore paginata a cursore

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And params { idDebitore: '#(identificativoDebitore)', cursor: '', limit: 2 }
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.results[*].idPosizioneDebitoria == [ '#(posizioni[2])', '#(posizioni[1])' ]
And match response.nextCursor == '#string'

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And params { idDebitore: '#(identificativoDebitore)', cursor: '#(response.nextCursor)', limit: 2 }
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.results[*].idPosizioneDebitoria == [ '#(posizioni[0])' ]
And match response.nextCursor == '#notpresent'

@bug @pendenze-api-59
Scenario: limit pari a zero

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And params { idDebitore: '#(identificativoDebitore)', limit: 0 }
And headers idA2ABasicAutenticationHeader
When method get
Then status 400
