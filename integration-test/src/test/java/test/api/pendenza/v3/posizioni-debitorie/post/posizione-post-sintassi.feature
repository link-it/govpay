Feature: Validazione sintattica della creazione di una posizione debitoria

Background:

* callonce read('classpath:utils/common-utils.feature')
* callonce read('classpath:configurazione/v1/anagrafica.feature')

* def pendenzeV3Baseurl = getGovPayApiBaseUrl({api: 'pendenze', versione: 'v3', autenticazione: 'basic'})
* def codDocumento = 'V3-' + getCurrentTimeMillis()
* def identificativoDebitore = 'RSSMRA30A01H501I'
* def posizioneDebitoria = read('../msg/posizione-unica.json')
* def soggetto = posizioneDebitoria.debitori[0].soggetto
* def opzione = posizioneDebitoria.debitori[0].opzioniPagamento[0]
* def pendenza = opzione.pendenze[0]
* def voce = pendenza.voci[0]
* def stringa141 = 'x'.repeat(141)
* def seiVoci = karate.map([1, 2, 3, 4, 5, 6], function(i){ return karate.merge(voce, { idVocePendenza: '' + i }) })

# Il componente valida il corpo con le regole del contratto e restituisce un
# problem+json (RFC 9457) con il campo e la regola violata nel dettaglio.

Scenario Outline: <campo> non valido: <caso>

* set <campoRichiesta> = <valore>

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 400
And match responseHeaders['Content-Type'][0] contains 'application/problem+json'
And match response == { status: 400, title: 'Bad Request', detail: '#string', instance: '#string' }
And match response.detail contains <dettaglio>

Examples:
| campo | caso | campoRichiesta | valore | dettaglio |
| codDocumento | assente | posizioneDebitoria.codDocumento | null | 'codDocumento: must not be null' |
| codDocumento | caratteri non ammessi | posizioneDebitoria.codDocumento | 'cod documento' | 'codDocumento: must match' |
| codDocumento | 36 caratteri | posizioneDebitoria.codDocumento | 'x'.repeat(36) | 'codDocumento: must match' |
| idDominio | assente | posizioneDebitoria.idDominio | null | 'idDominio: must not be null' |
| idDominio | non di 11 cifre | posizioneDebitoria.idDominio | '1234567890' | 'idDominio: must match' |
| idUnitaOperativa | caratteri non ammessi | posizioneDebitoria.idUnitaOperativa | 'UO 1' | 'idUnitaOperativa: must match' |
| descrizione | assente | posizioneDebitoria.descrizione | null | 'descrizione: must not be null' |
| descrizione | 141 caratteri | posizioneDebitoria.descrizione | stringa141 | 'descrizione: size must be between 0 and 140' |
| debitori | assente | posizioneDebitoria.debitori | null | 'debitori: must not be null' |
| debitori | vuoto | posizioneDebitoria.debitori | [] | 'debitori: size must be between 1' |
| soggetto | assente | posizioneDebitoria.debitori[0].soggetto | null | 'debitori[0].soggetto: must not be null' |
| soggetto.identificativo | assente | soggetto.identificativo | null | 'debitori[0].soggetto.identificativo: must not be null' |
| soggetto.identificativo | 1 carattere | soggetto.identificativo | 'X' | 'debitori[0].soggetto.identificativo: size must be between 2 and 16' |
| soggetto.identificativo | 17 caratteri | soggetto.identificativo | 'RSSMRA30A01H501IX' | 'debitori[0].soggetto.identificativo: size must be between 2 and 16' |
| soggetto.anagrafica | 71 caratteri | soggetto.anagrafica | 'x'.repeat(71) | 'debitori[0].soggetto.anagrafica: size must be between 1 and 70' |
| soggetto.nazione | minuscolo | soggetto.nazione | 'it' | 'debitori[0].soggetto.nazione: must match' |
| soggetto.cellulare | formato | soggetto.cellulare | '3331234567' | 'debitori[0].soggetto.cellulare: must match' |
| opzioniPagamento | vuoto | posizioneDebitoria.debitori[0].opzioniPagamento | [] | 'debitori[0].opzioniPagamento: size must be between 1' |
| opzioniPagamento.pendenze | vuoto | opzione.pendenze | [] | 'debitori[0].opzioniPagamento[0].pendenze: size must be between 1' |
| opzioniPagamento.tipologia | piano rateale con una rata | opzione.tipologia | 'PIANO_RATEALE' | 'debitori[0].opzioniPagamento[0].pendenze: size must be between 2' |
| pendenza.idPendenza | assente | pendenza.idPendenza | null | 'pendenze[0].idPendenza: must not be null' |
| pendenza.idPendenza | caratteri non ammessi | pendenza.idPendenza | 'id pendenza' | 'pendenze[0].idPendenza: must match' |
| pendenza.idTipoPendenza | assente | pendenza.idTipoPendenza | null | 'pendenze[0].idTipoPendenza: must not be null' |
| pendenza.causale | 141 caratteri | pendenza.causale | stringa141 | 'pendenze[0].causale: size must be between 0 and 140' |
| pendenza.importo | assente | pendenza.importo | null | 'pendenze[0].importo: must not be null' |
| pendenza.importo | negativo | pendenza.importo | -1 | 'pendenze[0].importo: must be greater than or equal to 0' |
| pendenza.numeroAvviso | non di 18 cifre | pendenza.numeroAvviso | '30000000000000000' | 'pendenze[0].numeroAvviso: must match' |
| pendenza.voci | assente | pendenza.voci | null | 'pendenze[0].voci: must not be null' |
| pendenza.voci | vuoto | pendenza.voci | [] | 'pendenze[0].voci: size must be between 1 and 5' |
| pendenza.voci | sei voci | pendenza.voci | seiVoci | 'pendenze[0].voci: size must be between 1 and 5' |
| dettaglioContabile.annoCompetenza | assente | voce.dettaglioContabile | [ { tipo: 'CIVILISTICO', importo: 100.99 } ] | 'voci[0].dettaglioContabile[0].annoCompetenza: must not be null' |
| dettaglioContabile.annoCompetenza | di due cifre | voce.dettaglioContabile | [ { tipo: 'CIVILISTICO', annoCompetenza: '26', importo: 100.99 } ] | 'voci[0].dettaglioContabile[0].annoCompetenza: must match' |
| dettaglioContabile.importo | zero | voce.dettaglioContabile | [ { tipo: 'SPESE_NOTIFICA', importo: 0 } ] | 'voci[0].dettaglioContabile[0].importo: must be greater than or equal to 0.01' |
| dettaglioContabile.tipoIncasso | assente | voce.dettaglioContabile | [ { tipo: 'INCASSO_TIPICO', annoCompetenza: '2026', importo: 100.99 } ] | 'voci[0].dettaglioContabile[0].tipoIncasso: must not be null' |

Scenario Outline: Corpo non leggibile: <caso>

* set <campoRichiesta> = <valore>

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 400
And match response contains { status: 400, detail: 'Body della richiesta non leggibile.' }

Examples:
| caso | campoRichiesta | valore |
| tipo del soggetto fuori dominio | soggetto.tipo | 'X' |
| tipologia di opzione fuori dominio | opzione.tipologia | 'RATEALE' |
| tipo di riferimento della voce fuori dominio | voce.tipoRiferimento | 'TRIBUTO' |
| data di pubblicazione non valida | posizioneDebitoria.dataPubblicazione | '2030-13-45' |
| importo non numerico | pendenza.importo | 'cento' |
| tipo di dettaglio contabile non ammesso in scrittura | voce.dettaglioContabile | [ { tipo: 'UNKNOWN_ENTRIES', entries: [] } ] |

Scenario: Corpo non JSON

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And header Content-Type = 'application/json'
And request '{ codDocumento: '
When method post
Then status 400
And match response contains { status: 400, detail: 'Body della richiesta non leggibile.' }

Scenario: Corpo assente

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And header Content-Type = 'application/json'
And request ''
When method post
Then status 400
And match response contains { status: 400, detail: 'body della richiesta mancante' }

Scenario: Content-Type non supportato

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And header Content-Type = 'text/plain'
And request 'posizione'
When method post
Then status 415
And match response contains { status: 415, title: 'Unsupported Media Type' }
