Feature: Opzioni di pagamento di una posizione debitoria

Background:

* callonce read('classpath:utils/common-utils.feature')
* callonce read('classpath:configurazione/v1/anagrafica.feature')

* def pendenzeV3Baseurl = getGovPayApiBaseUrl({api: 'pendenze', versione: 'v3', autenticazione: 'basic'})
* def codDocumento = 'V3-' + getCurrentTimeMillis()
* def identificativoDebitore = 'RSSMRA30A01H501I'
* def posizioneDebitoria = read('../msg/posizione-unica.json')
* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* def idPosizioneDebitoria = creata.idPosizioneDebitoria
* def opzioneUnica = creata.response.debitori[0].opzioniPagamento[0]
* def pendenzaUnica = opzioneUnica.pendenze[0]
* def jsonPatch = { 'Content-Type': 'application/json-patch+json' }
* def pendenzaRisposta = read('../msg/pendenza-risposta.json')
* def nuovaRata =
"""
function(suffisso, importo) {
	return { idPendenza: codDocumento + '-' + suffisso, idTipoPendenza: codEntrataSegreteria, causale: 'Rata ' + suffisso, importo: importo,
		voci: [ { idVocePendenza: '1', importo: importo, descrizione: 'Rata ' + suffisso, tipoRiferimento: 'RIFERIMENTO_ENTRATA', codEntrata: codEntrataSegreteria } ] };
}
"""
* def pianoRateale = [ { identificativoDebitore: '#(identificativoDebitore)', opzionePagamento: { tipologia: 'PIANO_RATEALE', pendenze: [ '#(nuovaRata("R1", 50))', '#(nuovaRata("R2", 50.99))' ] } } ]

Scenario: Aggiunta di un piano rateale e di una rata

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria, 'opzioni-pagamento'
And headers idA2ABasicAutenticationHeader
And request pianoRateale
When method post
Then status 201
And match response == '#[1]'
And match response[0] contains { tipologia: 'PIANO_RATEALE', idOpzionePagamento: '#uuid', stato: 'DISPONIBILE' }
And match each response[0].pendenze == pendenzaRisposta
And match response[0].pendenze[*].numeroRata == [ 1, 2 ]
* def idPiano = response[0].idOpzionePagamento

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria, 'opzioni-pagamento', idPiano, 'pendenze'
And headers idA2ABasicAutenticationHeader
And request nuovaRata('R3', 25)
When method post
Then status 201
And match response contains { idPendenza: '#(codDocumento + "-R3")', numeroRata: 3, importo: 25, stato: 'NON_ESEGUITO' }
And match response.opzionePagamento contains { tipologia: 'PIANO_RATEALE', idOpzionePagamento: '#(idPiano)' }
And match response.posizioneDebitoria.idPosizioneDebitoria == idPosizioneDebitoria

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.debitori[0].opzioniPagamento[*].tipologia == [ 'SOLUZIONE_UNICA', 'PIANO_RATEALE' ]
And match response.debitori[0].opzioniPagamento[1].pendenze[*].importo == [ 50, 50.99, 25 ]

Scenario: Opzione per un debitore che non e' nella posizione

* set pianoRateale[0].identificativoDebitore = 'DEBITOREASSENTE'

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria, 'opzioni-pagamento'
And headers idA2ABasicAutenticationHeader
And request pianoRateale
When method post
Then status 400
And match response.detail contains "il comando deve indicare un'opzione per ciascun debitore della posizione e nessun altro"

Scenario: Rata con un idPendenza gia' usato

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria, 'opzioni-pagamento', opzioneUnica.idOpzionePagamento, 'pendenze'
And headers idA2ABasicAutenticationHeader
And request nuovaRata('U', 10)
When method post
Then status 409
And match response.detail == "esiste gia' una pendenza con idPendenza [" + codDocumento + "-U] per questa applicazione"

Scenario: Rata su un'opzione inesistente

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria, 'opzioni-pagamento', '00000000-0000-0000-0000-000000000000', 'pendenze'
And headers idA2ABasicAutenticationHeader
And request nuovaRata('X', 10)
When method post
Then status 404
And match response.detail == 'nessuna opzione di pagamento [00000000-0000-0000-0000-000000000000] per idPosizioneDebitoria [' + idPosizioneDebitoria + ']'

Scenario: Annullamento e ripristino di un'opzione

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria, 'opzioni-pagamento', opzioneUnica.idOpzionePagamento
And headers idA2ABasicAutenticationHeader
And headers jsonPatch
And request [ { op: 'replace', path: '/stato', value: 'ANNULLATA' } ]
When method patch
Then status 200

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, pendenzaUnica.idPendenza
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.stato == 'ANNULLATO'
And match response.opzionePagamento.stato == 'ANNULLATA'

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria, 'opzioni-pagamento', opzioneUnica.idOpzionePagamento
And headers idA2ABasicAutenticationHeader
And headers jsonPatch
And request [ { op: 'replace', path: '/stato', value: 'DISPONIBILE' } ]
When method patch
Then status 200

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, pendenzaUnica.idPendenza
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.stato == 'NON_ESEGUITO'
And match response.opzionePagamento.stato == 'DISPONIBILE'

Scenario: Notifica SEND dell'opzione

* def sendNav = '3' + (pendenzaUnica.numeroAvviso.slice(1) == '99999999999999999' ? '00000000000000000' : '99999999999999999')

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria, 'opzioni-pagamento', opzioneUnica.idOpzionePagamento
And headers idA2ABasicAutenticationHeader
And headers jsonPatch
And request [ { op: 'replace', path: '/sendAbilitato', value: true }, { op: 'replace', path: '/sendNav', value: '#(sendNav)' } ]
When method patch
Then status 200

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.debitori[0].opzioniPagamento[0] contains { sendAbilitato: true, sendNav: '#(sendNav)' }

Scenario Outline: Aggiornamento dell'opzione non valido: <caso>

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria, 'opzioni-pagamento', opzioneUnica.idOpzionePagamento
And headers idA2ABasicAutenticationHeader
And headers jsonPatch
And request <patch>
When method patch
Then status 400
And match response.detail contains <dettaglio>

Examples:
| caso | patch | dettaglio |
| attivazione richiesta dal chiamante | [ { op: 'replace', path: '/stato', value: 'ATTIVATA' } ] | "'stato' puo' essere impostato solo a 'ANNULLATA' o 'DISPONIBILE'" |
| stato e notifica SEND insieme | [ { op: 'replace', path: '/stato', value: 'ANNULLATA' }, { op: 'replace', path: '/sendAbilitato', value: true } ] | 'lo stato e la notifica SEND non si modificano nella stessa richiesta' |
| NAV SEND senza notifica SEND | [ { op: 'replace', path: '/sendNav', value: '301234567890123456' } ] | "'sendNav' e' ammesso solo con la notifica SEND abilitata" |
| NAV SEND uguale al numero avviso | [ { op: 'replace', path: '/sendAbilitato', value: true }, { op: 'replace', path: '/sendNav', value: '#(pendenzaUnica.numeroAvviso)' } ] | "non puo' coincidere con il numero avviso della pendenza stessa" |

Scenario Outline: Opzione non trovata: <caso>

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, idPosizioneDebitoria, 'opzioni-pagamento', '<idOpzione>'
And headers idA2ABasicAutenticationHeader
And headers jsonPatch
And request [ { op: 'replace', path: '/stato', value: 'ANNULLATA' } ]
When method patch
Then status <status>

Examples:
| caso | idOpzione | status |
| identificativo non UUID | opzione-1 | 400 |
| opzione inesistente | 00000000-0000-0000-0000-000000000000 | 404 |
