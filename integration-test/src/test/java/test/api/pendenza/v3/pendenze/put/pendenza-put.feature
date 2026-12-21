Feature: Aggiornamento di una pendenza

Background:

* callonce read('classpath:utils/common-utils.feature')
* callonce read('classpath:configurazione/v1/anagrafica.feature')

* def pendenzeV3Baseurl = getGovPayApiBaseUrl({api: 'pendenze', versione: 'v3', autenticazione: 'basic'})
* def codDocumento = 'V3-' + getCurrentTimeMillis()
* def identificativoDebitore = 'RSSMRA30A01H501I'
* def posizioneDebitoria = read('../../posizioni-debitorie/msg/posizione-unica.json')
* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* def opzione = creata.response.debitori[0].opzioniPagamento[0]
* def pendenzaCreata = opzione.pendenze[0]
* def idPendenza = pendenzaCreata.idPendenza
# stessa struttura dati della creazione (NuovaPendenza)
* copy pendenzaPut = posizioneDebitoria.debitori[0].opzioniPagamento[0].pendenze[0]

Scenario: Aggiornamento di causale, importo e voci

* set pendenzaPut.causale = 'Diritti di segreteria aggiornati'
* set pendenzaPut.importo = 150.50
* set pendenzaPut.voci[0].importo = 100.50
* set pendenzaPut.voci[0].descrizione = 'Diritti di segreteria aggiornati'
* set pendenzaPut.voci[1] = { idVocePendenza: '2', importo: 50, descrizione: 'Diritti di urgenza', tipoRiferimento: 'RIFERIMENTO_ENTRATA', codEntrata: '#(codEntrataSegreteria)' }

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza
And headers idA2ABasicAutenticationHeader
And request pendenzaPut
When method put
Then status 200

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response contains { causale: 'Diritti di segreteria aggiornati', importo: 150.5, numeroAvviso: '#(pendenzaCreata.numeroAvviso)', stato: 'NON_ESEGUITO' }
And match response.voci[*].idVocePendenza == [ '1', '2' ]
And match response.voci[*].importo == [ 100.5, 50 ]

Scenario: Numero avviso ripetuto con lo stesso valore

* set pendenzaPut.numeroAvviso = pendenzaCreata.numeroAvviso
* set pendenzaPut.causale = 'Causale con numero avviso'

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza
And headers idA2ABasicAutenticationHeader
And request pendenzaPut
When method put
Then status 200

Scenario: Aggiornamento di una pendenza annullata

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria, 'opzioni-pagamento', opzione.idOpzionePagamento
And headers idA2ABasicAutenticationHeader
And header Content-Type = 'application/json-patch+json'
And request [ { op: 'replace', path: '/stato', value: 'ANNULLATA' } ]
When method patch
Then status 200

* set pendenzaPut.causale = 'Causale della pendenza annullata'

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza
And headers idA2ABasicAutenticationHeader
And request pendenzaPut
When method put
Then status 200

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response contains { causale: 'Causale della pendenza annullata', stato: 'ANNULLATO' }

Scenario: Rimozione di una voce e nuova data di scadenza dell'avviso

* set pendenzaPut.importo = 150.99
* set pendenzaPut.voci[1] = { idVocePendenza: '2', importo: 50, descrizione: 'Diritti di urgenza', tipoRiferimento: 'RIFERIMENTO_ENTRATA', codEntrata: '#(codEntrataSegreteria)' }

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza
And headers idA2ABasicAutenticationHeader
And request pendenzaPut
When method put
Then status 200

* copy pendenzaPut = posizioneDebitoria.debitori[0].opzioniPagamento[0].pendenze[0]
* set pendenzaPut.dataScadenzaAvviso = '2999-03-31'

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza
And headers idA2ABasicAutenticationHeader
And request pendenzaPut
When method put
Then status 200

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response contains { importo: 100.99, dataScadenzaAvviso: '2999-03-31', numeroAvviso: '#(pendenzaCreata.numeroAvviso)' }
And match response.voci[*].idVocePendenza == [ '1' ]

Scenario: Voce ripetuta

* set pendenzaPut.importo = 201.98
* set pendenzaPut.voci[1] = pendenzaPut.voci[0]

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza
And headers idA2ABasicAutenticationHeader
And request pendenzaPut
When method put
Then status 400
And match response.detail == "la voce [1] e' presente piu' volte nella richiesta"

Scenario: Voce con IBAN di accredito: l'IBAN non puo' cambiare

* def voceIban = { idVocePendenza: '1', importo: 100.99, descrizione: 'Diritti', tipoRiferimento: 'ENTRATA', ibanAccredito: '#(ibanAccredito)', tassonomia: '9/0101108TS/' }
* def posizioneDebitoria = read('../../posizioni-debitorie/msg/posizione-unica.json')
* set posizioneDebitoria.codDocumento = codDocumento + 'I'
* set posizioneDebitoria.debitori[0].opzioniPagamento[0].pendenze[0].idPendenza = codDocumento + 'I-U'
* set posizioneDebitoria.debitori[0].opzioniPagamento[0].pendenze[0].voci = [ '#(voceIban)' ]
* def creataIban = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* copy pendenzaPut = posizioneDebitoria.debitori[0].opzioniPagamento[0].pendenze[0]

* set pendenzaPut.voci[0].ibanAccredito = ibanAccreditoPostale

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, codDocumento + 'I-U'
And headers idA2ABasicAutenticationHeader
And request pendenzaPut
When method put
Then status 409
And match response.detail == "la voce [1] non puo' cambiare il riferimento (tributo/IBAN di accredito) rispetto all'originale"

* set pendenzaPut.voci[0].ibanAccredito = 'IT60X0542811101000000123456'

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, codDocumento + 'I-U'
And headers idA2ABasicAutenticationHeader
And request pendenzaPut
When method put
Then status 404
And match response.detail contains 'nessun IBAN [IT60X0542811101000000123456] censito per il dominio'

Scenario Outline: Aggiornamento in conflitto: <caso>

* set <campoRichiesta> = <valore>

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza
And headers idA2ABasicAutenticationHeader
And request pendenzaPut
When method put
Then status 409
And match response contains { status: 409, title: 'Conflict' }
And match response.detail contains <dettaglio>

Examples:
| caso | campoRichiesta | valore | dettaglio |
| numero avviso diverso | pendenzaPut.numeroAvviso | '301234567890123456' | "'numeroAvviso' non puo' cambiare rispetto all'originale" |
| entrata della voce diversa | pendenzaPut.voci[0].codEntrata | codDovuto | "la voce [1] non puo' cambiare il riferimento (tributo/IBAN di accredito) rispetto all'originale" |

Scenario Outline: Aggiornamento non valido: <caso>

* set <campoRichiesta> = <valore>

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza
And headers idA2ABasicAutenticationHeader
And request pendenzaPut
When method put
Then status 400
And match response.detail contains <dettaglio>

Examples:
| caso | campoRichiesta | valore | dettaglio |
| idPendenza diverso dal path | pendenzaPut.idPendenza | 'ALTRA' | "'idPendenza' nel body [ALTRA] non corrisponde a quello nel path" |
| voci assenti | pendenzaPut.voci | null | 'voci: must not be null' |
| importo diverso dalla somma delle voci | pendenzaPut.importo | 1 | 'ma la somma delle voci e' |
| importo negativo | pendenzaPut.importo | -1 | 'importo: must be greater than or equal to 0' |

Scenario: Pendenza inesistente

* set pendenzaPut.idPendenza = 'PENDENZA_INESISTENTE'

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, 'PENDENZA_INESISTENTE'
And headers idA2ABasicAutenticationHeader
And request pendenzaPut
When method put
Then status 404

Scenario: Pendenza di un'altra applicazione

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza
And headers idA2A2BasicAutenticationHeader
And request pendenzaPut
When method put
Then status 403
