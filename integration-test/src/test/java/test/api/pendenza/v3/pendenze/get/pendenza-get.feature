Feature: Lettura e ricerca delle pendenze

Background:

* callonce read('classpath:utils/common-utils.feature')
* callonce read('classpath:configurazione/v1/anagrafica.feature')

* def pendenzeV3Baseurl = getGovPayApiBaseUrl({api: 'pendenze', versione: 'v3', autenticazione: 'basic'})
* def codDocumento = 'V3-' + getCurrentTimeMillis()
* def identificativoDebitore = 'RSSMRA30A01H501I'
* def posizioneDebitoria = read('../../posizioni-debitorie/msg/posizione-unica.json')
* def creata = callonce read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* def pendenzaCreata = creata.response.debitori[0].opzioniPagamento[0].pendenze[0]
* def idPendenza = pendenzaCreata.idPendenza
* def pendenzaRisposta = read('../../posizioni-debitorie/msg/pendenza-risposta.json')

Scenario: Lettura della pendenza

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response contains pendenzaCreata
And match response.debitore == { tipo: 'F', identificativo: '#(identificativoDebitore)' }
And match response.posizioneDebitoria contains { idA2A: '#(idA2A)', idPosizioneDebitoria: '#(creata.idPosizioneDebitoria)', idDominio: '#(idDominio)', descrizione: '#(posizioneDebitoria.descrizione)' }
And match response.voci == '#[1]'
And match response.voci[0] contains { idVocePendenza: '1', importo: 100.99, descrizione: 'Diritti di segreteria', codEntrata: '#(codEntrataSegreteria)', indice: 1, stato: 'NON_ESEGUITO' }

Scenario: Pendenza inesistente

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, 'PENDENZA_INESISTENTE'
And headers idA2ABasicAutenticationHeader
When method get
Then status 404
And match response.detail == 'nessuna pendenza con idPendenza [PENDENZA_INESISTENTE] per idA2A [' + idA2A + ']'

Scenario: Pendenza di un'altra applicazione

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza
And headers idA2A2BasicAutenticationHeader
When method get
Then status 403

Scenario: Ricerca per numero avviso

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A
And param numeroAvviso = pendenzaCreata.numeroAvviso
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.results == '#[1]'
And match response.results[0] contains { idPendenza: '#(idPendenza)', numeroAvviso: '#(pendenzaCreata.numeroAvviso)' }
And match response.results[0].posizioneDebitoria.idPosizioneDebitoria == creata.idPosizioneDebitoria

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A
And params { numeroAvviso: '#(pendenzaCreata.numeroAvviso)', idDominio: '#(idDominio)' }
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.results == '#[1]'

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A
And params { numeroAvviso: '#(pendenzaCreata.numeroAvviso)', idDominio: '12345678999' }
And headers idA2ABasicAutenticationHeader
When method get
Then status 404
And match response.detail == 'nessun dominio con idDominio [12345678999]'

Scenario: Ricerca senza numero avviso

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A
And param idDominio = idDominio
And headers idA2ABasicAutenticationHeader
When method get
Then status 400
And match response.detail == "Parametro obbligatorio mancante: 'numeroAvviso'."

Scenario: Ricevute e rendicontazioni di una pendenza non pagata

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza, 'ricevute'
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response == { results: [], pagination: { offset: 0, limit: 25, hasNextPage: false } }

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza, 'ricevute', 'IUR_INESISTENTE'
And headers idA2ABasicAutenticationHeader
When method get
Then status 404
And match response.detail == 'nessuna ricevuta con iur [IUR_INESISTENTE] per idPendenza [' + idPendenza + ']'

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza, 'rendicontazioni'
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response == { results: [], pagination: { offset: 0, limit: 25, hasNextPage: false } }

Scenario: Ricevute e rendicontazioni di una pendenza inesistente

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, 'PENDENZA_INESISTENTE', 'ricevute'
And headers idA2ABasicAutenticationHeader
When method get
Then status 404

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, 'PENDENZA_INESISTENTE', 'rendicontazioni'
And headers idA2ABasicAutenticationHeader
When method get
Then status 404

@bug @pendenze-api-58
Scenario Outline: Prima pagina a cursore: <risorsa>

Given url pendenzeV3Baseurl
And path <percorso>
And params <parametri>
And headers idA2ABasicAutenticationHeader
When method get
Then status 200

Examples:
| risorsa | percorso | parametri |
| pendenze per numero avviso | '/pendenze', idA2A | { numeroAvviso: '#(pendenzaCreata.numeroAvviso)', cursor: '' } |
| ricevute | '/pendenze', idA2A, idPendenza, 'ricevute' | { cursor: '' } |
| rendicontazioni | '/pendenze', idA2A, idPendenza, 'rendicontazioni' | { cursor: '' } |

@bug @pendenze-api-59
Scenario Outline: limit pari a zero: <risorsa>

Given url pendenzeV3Baseurl
And path <percorso>
And params <parametri>
And headers idA2ABasicAutenticationHeader
When method get
Then status 400

Examples:
| risorsa | percorso | parametri |
| pendenze per numero avviso | '/pendenze', idA2A | { numeroAvviso: '#(pendenzaCreata.numeroAvviso)', limit: 0 } |
| ricevute | '/pendenze', idA2A, idPendenza, 'ricevute' | { limit: 0 } |
| rendicontazioni | '/pendenze', idA2A, idPendenza, 'rendicontazioni' | { limit: 0 } |
