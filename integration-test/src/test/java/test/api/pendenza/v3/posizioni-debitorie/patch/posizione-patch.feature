Feature: Aggiornamento di una posizione debitoria

Background:

* callonce read('classpath:utils/common-utils.feature')
* callonce read('classpath:configurazione/v1/anagrafica.feature')

* def pendenzeV3Baseurl = getGovPayApiBaseUrl({api: 'pendenze', versione: 'v3', autenticazione: 'basic'})
* def codDocumento = 'V3-' + getCurrentTimeMillis()
* def identificativoDebitore = 'RSSMRA30A01H501I'
* def posizioneDebitoria = read('../msg/posizione-unica.json')
* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* def idPosizioneDebitoria = creata.idPosizioneDebitoria
* def jsonPatch = { 'Content-Type': 'application/json-patch+json' }

Scenario: Aggiornamento della descrizione

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria
And headers idA2ABasicAutenticationHeader
And headers jsonPatch
And request [ { op: 'replace', path: '/descrizione', value: 'Descrizione aggiornata' } ]
When method patch
Then status 200

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.descrizione == 'Descrizione aggiornata'
# i debitori e le opzioni non cambiano
And match response.debitori == creata.response.debitori

Scenario Outline: Aggiornamento non valido: <caso>

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria
And headers idA2ABasicAutenticationHeader
And headers jsonPatch
And request <patch>
When method patch
Then status 400
And match response.detail contains <dettaglio>

Examples:
| caso | patch | dettaglio |
| path non modificabile | [ { op: 'replace', path: '/idDominio', value: '12345678902' } ] | 'path [/idDominio] non supportato per questa risorsa' |
| rimozione della descrizione | [ { op: 'remove', path: '/descrizione' } ] | "'descrizione' e' obbligatoria" |
| descrizione di 141 caratteri | [ { op: 'replace', path: '/descrizione', value: '#("x".repeat(141))' } ] | "'descrizione' non puo' superare 140 caratteri" |
| operazione non ammessa | [ { op: 'move', path: '/descrizione', value: 'x' } ] | 'Body della richiesta non leggibile.' |
| path assente | [ { op: 'replace', value: 'x' } ] | 'path: must not be null' |
| pubblicazione futura su posizione pubblicata | [ { op: 'replace', path: '/dataPubblicazione', value: '2999-01-01' } ] | "non puo' essere futura su una posizione gia' pubblicata" |

Scenario: Content-Type diverso da JSON Patch

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria
And headers idA2ABasicAutenticationHeader
And request [ { op: 'replace', path: '/descrizione', value: 'x' } ]
When method patch
Then status 415

Scenario: Posizione inesistente

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, 'POSIZIONE_INESISTENTE'
And headers idA2ABasicAutenticationHeader
And headers jsonPatch
And request [ { op: 'replace', path: '/descrizione', value: 'x' } ]
When method patch
Then status 404

Scenario: Posizione di un'altra applicazione

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria
And headers idA2A2BasicAutenticationHeader
And headers jsonPatch
And request [ { op: 'replace', path: '/descrizione', value: 'x' } ]
When method patch
Then status 403
