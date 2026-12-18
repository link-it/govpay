Feature: Debitori di una posizione debitoria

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
* def pendenzaRisposta = read('../msg/pendenza-risposta.json')

* def identificativoCoobbligato = 'VRDGPP80A01H501U'
* def coobbligato =
"""
{
	soggetto: { tipo: 'F', identificativo: '#(identificativoCoobbligato)', anagrafica: 'Giuseppe Verdi' },
	opzioniPagamento: [
		{
			tipologia: 'SOLUZIONE_UNICA',
			pendenze: [
				{
					idPendenza: '#(codDocumento + "-D2")',
					idTipoPendenza: '#(codEntrataSegreteria)',
					importo: 50,
					voci: [ { idVocePendenza: '1', importo: 50, descrizione: 'Quota del coobbligato', tipoRiferimento: 'RIFERIMENTO_ENTRATA', codEntrata: '#(codEntrataSegreteria)' } ]
				}
			]
		}
	]
}
"""

Scenario: Aggiunta, aggiornamento e rimozione di un debitore

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria, 'debitori'
And headers idA2ABasicAutenticationHeader
And request coobbligato
When method post
Then status 201
And match response.soggetto == coobbligato.soggetto
And match response.opzioniPagamento[0] contains { tipologia: 'SOLUZIONE_UNICA', idOpzionePagamento: '#uuid', stato: 'DISPONIBILE' }
And match response.opzioniPagamento[0].pendenze[0] == pendenzaRisposta
And match response.opzioniPagamento[0].pendenze[0] contains { idPendenza: '#(codDocumento + "-D2")', importo: 50 }

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria, 'debitori', identificativoCoobbligato
And headers idA2ABasicAutenticationHeader
And headers jsonPatch
And request [ { op: 'replace', path: '/soggetto/email', value: 'g.verdi@testmail.it' }, { op: 'add', path: '/soggetto/localita', value: 'Roma' } ]
When method patch
Then status 200
And match response.soggetto contains { identificativo: '#(identificativoCoobbligato)', email: 'g.verdi@testmail.it', localita: 'Roma' }

# la posizione ha due debitori e la ricerca la trova per ciascuno
Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.debitori[*].soggetto.identificativo == [ '#(identificativoDebitore)', '#(identificativoCoobbligato)' ]

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And param idDebitore = identificativoCoobbligato
And param limit = 200
And param sort = 'dataCreazione:desc'
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.results[*].idPosizioneDebitoria contains idPosizioneDebitoria

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria, 'debitori', identificativoCoobbligato
And headers idA2ABasicAutenticationHeader
When method delete
Then status 204

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.debitori[*].soggetto.identificativo == [ '#(identificativoDebitore)' ]

# un debitore rimosso non si aggiorna ne' si rimuove di nuovo
Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria, 'debitori', identificativoCoobbligato
And headers idA2ABasicAutenticationHeader
When method delete
Then status 404

Scenario: Debitore gia' presente nella posizione

* set coobbligato.soggetto.identificativo = identificativoDebitore

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria, 'debitori'
And headers idA2ABasicAutenticationHeader
And request coobbligato
When method post
Then status 400
And match response.detail == "piu' debitori della posizione hanno lo stesso identificativo [" + identificativoDebitore + "]"

Scenario: Debitore con un idPendenza gia' usato

* set coobbligato.opzioniPagamento[0].pendenze[0].idPendenza = codDocumento + '-U'

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria, 'debitori'
And headers idA2ABasicAutenticationHeader
And request coobbligato
When method post
Then status 409
And match response.detail == "esiste gia' una pendenza con idPendenza [" + codDocumento + "-U] per questa applicazione"

Scenario Outline: Aggiornamento del debitore non valido: <caso>

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria, 'debitori', identificativoDebitore
And headers idA2ABasicAutenticationHeader
And headers jsonPatch
And request <patch>
When method patch
Then status 400
And match response.detail contains <dettaglio>

Examples:
| caso | patch | dettaglio |
| rimozione dell'identificativo | [ { op: 'remove', path: '/soggetto/identificativo' } ] | "'identificativo' e' obbligatorio" |
| path non modificabile | [ { op: 'replace', path: '/opzioniPagamento', value: [] } ] | 'path [/opzioniPagamento] non supportato per questa risorsa' |

Scenario: Aggiornamento di un debitore inesistente

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria, 'debitori', 'DEBITOREASSENTE'
And headers idA2ABasicAutenticationHeader
And headers jsonPatch
And request [ { op: 'replace', path: '/soggetto/email', value: 'a@b.it' } ]
When method patch
Then status 404
And match response.detail == 'nessun debitore [DEBITOREASSENTE] nella posizione debitoria [' + idPosizioneDebitoria + ']'
