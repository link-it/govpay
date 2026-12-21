Feature: Validazione semantica della creazione di una posizione debitoria

Background:

* callonce read('classpath:utils/common-utils.feature')
* callonce read('classpath:configurazione/v1/anagrafica.feature')
* callonce read('classpath:configurazione/v1/anagrafica_estesa.feature')

* def pendenzeV3Baseurl = getGovPayApiBaseUrl({api: 'pendenze', versione: 'v3', autenticazione: 'basic'})
* def codDocumento = 'V3-' + getCurrentTimeMillis()
* def identificativoDebitore = 'RSSMRA30A01H501I'
* def posizioneDebitoria = read('../msg/posizione-unica.json')
* def debitore = posizioneDebitoria.debitori[0]
* def opzione = debitore.opzioniPagamento[0]
* def pendenza = opzione.pendenze[0]
* def voce = pendenza.voci[0]

# numero avviso con aux digit 3 e codice di segregazione 00 del dominio di test
* def costruisciNumeroAvviso =
"""
function(riferimento) {
	var BigInteger = Java.type('java.math.BigInteger');
	var checkDigit = new BigInteger('300' + riferimento).mod(new BigInteger('93')).intValue();
	return '300' + riferimento + (checkDigit < 10 ? '0' + checkDigit : '' + checkDigit);
}
"""

Scenario Outline: Riferimento inesistente: <caso>

* set <campoRichiesta> = <valore>

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 404
And match response contains { status: 404, title: 'Not Found' }
And match response.detail contains <dettaglio>

Examples:
| caso | campoRichiesta | valore | dettaglio |
| dominio | posizioneDebitoria.idDominio | '12345678999' | 'nessun dominio con idDominio [12345678999]' |
| unita' operativa | posizioneDebitoria.idUnitaOperativa | 'UO_INESISTENTE' | "nessuna unita' operativa con idUnitaOperativa [UO_INESISTENTE]" |
| tipo pendenza | pendenza.idTipoPendenza | 'TIPO_INESISTENTE' | 'nessun tipo pendenza [TIPO_INESISTENTE]' |
| entrata | voce.codEntrata | 'ENTRATA_INESISTENTE' | 'nessun tipo tributo con codEntrata [ENTRATA_INESISTENTE]' |

Scenario: IBAN di accredito non censito per il dominio

* set pendenza.voci = [ { idVocePendenza: '1', importo: 100.99, descrizione: 'Diritti', tipoRiferimento: 'ENTRATA', ibanAccredito: 'IT60X0542811101000000123456', tassonomia: '9/0101108TS/' } ]

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 404
And match response.detail contains 'nessun IBAN [IT60X0542811101000000123456] censito per il dominio'

Scenario: Importo della pendenza diverso dalla somma delle voci

* set pendenza.importo = 200

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 400
And match response.detail == "la pendenza [" + pendenza.idPendenza + "] ha importo 200.0 ma la somma delle voci e' 100.99"

Scenario: Voci con lo stesso idVocePendenza

* set pendenza.importo = 201.98
* set pendenza.voci = [ '#(voce)', '#(voce)' ]

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 400
And match response.detail == "la pendenza [" + pendenza.idPendenza + "] ha piu' voci con lo stesso idVocePendenza [1]"

Scenario: Debitori con lo stesso identificativo

* copy altroDebitore = debitore
* set altroDebitore.opzioniPagamento[0].pendenze[0].idPendenza = codDocumento + '-ALTRO'
* set posizioneDebitoria.debitori = [ '#(debitore)', '#(altroDebitore)' ]

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 400
And match response.detail == "piu' debitori della posizione hanno lo stesso identificativo [" + identificativoDebitore + "]"

Scenario: codDocumento gia' usato dall'applicazione sullo stesso dominio

* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* set pendenza.idPendenza = codDocumento + '-BIS'

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 409
And match response contains { status: 409, title: 'Conflict' }
And match response.detail == "esiste gia' una posizione debitoria con codDocumento [" + codDocumento + "] per questa applicazione e questo dominio"

Scenario: idPendenza gia' usato dall'applicazione in un'altra posizione

* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* set posizioneDebitoria.codDocumento = codDocumento + '-BIS'

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 409
And match response.detail == "esiste gia' una pendenza con idPendenza [" + pendenza.idPendenza + "] per questa applicazione"

Scenario: Numero avviso con check digit errato

* def riferimento = (getCurrentTimeMillis() + '').slice(-13)
* def numeroAvviso = costruisciNumeroAvviso(riferimento)
* def checkDigitErrato = numeroAvviso.slice(-2) == '00' ? '01' : '00'
* set pendenza.numeroAvviso = numeroAvviso.slice(0, 16) + checkDigitErrato

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 400
And match response.detail contains 'check digit [' + checkDigitErrato + '] non coerente'

Scenario: Numero avviso gia' usato da un'altra pendenza del dominio

* set pendenza.numeroAvviso = costruisciNumeroAvviso((getCurrentTimeMillis() + '').slice(-13))
* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* def idPendenzaOriginale = pendenza.idPendenza
* set posizioneDebitoria.codDocumento = codDocumento + '-BIS'
* set pendenza.idPendenza = codDocumento + '-BIS'

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 400
And match response.detail contains "numeroAvviso [" + pendenza.numeroAvviso + "] gia' usato da un'altra pendenza dello stesso dominio [" + idPendenzaOriginale + "]"

Scenario: Data di pubblicazione oltre sette giorni

* def dataPubblicazione = java.time.LocalDate.now().plusDays(30).toString()
* set posizioneDebitoria.dataPubblicazione = dataPubblicazione

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 400
And match response.detail == "'dataPubblicazione' [" + dataPubblicazione + "] supera di oltre 7 giorni la data corrente"

Scenario: Data di pubblicazione non antecedente la scadenza

* def dataPubblicazione = java.time.LocalDate.now().plusDays(3).toString()
* def dataScadenza = java.time.LocalDate.now().plusDays(2).toString()
* set posizioneDebitoria.dataPubblicazione = dataPubblicazione
* set opzione.dataScadenza = dataScadenza

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 400
And match response.detail == "'dataPubblicazione' [" + dataPubblicazione + "] deve essere antecedente alla scadenza [" + dataScadenza + "] della pendenza [" + pendenza.idPendenza + "]"

Scenario Outline: Dettaglio contabile <tipo> con <numero> riferimenti alternativi

* set voce.dettaglioContabile = [ <dettaglio> ]

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 400
And match response.detail == 'la voce [1] ha un dettaglioContabile <tipo> con <numero> tra <alternativi> valorizzati: deve essere presente esattamente uno'

Examples:
| tipo | numero | alternativi | dettaglio |
| CORRISPETTIVO_DL118 | 0 | capitolo/accertamento/pianoFinanziario5Livello | { tipo: 'CORRISPETTIVO_DL118', annoCompetenza: '2026', importo: 100.99 } |
| CORRISPETTIVO_DL118 | 2 | capitolo/accertamento/pianoFinanziario5Livello | { tipo: 'CORRISPETTIVO_DL118', annoCompetenza: '2026', capitolo: '1234', accertamento: '2026/1', importo: 100.99 } |
| CIVILISTICO | 0 | conto/commessa/nrDocumento | { tipo: 'CIVILISTICO', annoCompetenza: '2026', importo: 100.99 } |
| CIVILISTICO | 2 | conto/commessa/nrDocumento | { tipo: 'CIVILISTICO', annoCompetenza: '2026', conto: 'C1', commessa: 'K1', importo: 100.99 } |

Scenario: Dettaglio contabile INCASSO_TIPICO con emissione fattura e numero documento

* set voce.dettaglioContabile = [ { tipo: 'INCASSO_TIPICO', annoCompetenza: '2026', tipoIncasso: 'DIRITTI', emissioneFattura: 'SI', nrDocumento: 'D1', importo: 100.99 } ]

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 400
And match response.detail == 'la voce [1] ha un dettaglioContabile INCASSO_TIPICO con sia emissioneFattura sia nrDocumento: sono alternativi, non ammessi insieme'

Scenario: Tipo pendenza non configurato per il dominio

# Il tipo DOVUTO e' configurato solo per il dominio di test principale
* set posizioneDebitoria.idDominio = idDominio_2
* set pendenza.idTipoPendenza = codDovuto
* set pendenza.voci = [ { idVocePendenza: '1', importo: 100.99, descrizione: 'Dovuto', tipoRiferimento: 'ENTRATA', ibanAccredito: '#(ibanAccredito_2)', tassonomia: '9/0101108TS/' } ]

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 404
And match response.detail contains 'nessun tipo pendenza [' + codDovuto + '] configurato per il dominio'
