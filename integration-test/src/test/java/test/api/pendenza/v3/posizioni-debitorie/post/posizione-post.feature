Feature: Creazione di una posizione debitoria

Background:

* callonce read('classpath:utils/common-utils.feature')
* callonce read('classpath:configurazione/v1/anagrafica.feature')

* def pendenzeV3Baseurl = getGovPayApiBaseUrl({api: 'pendenze', versione: 'v3', autenticazione: 'basic'})
* def codDocumento = 'V3-' + getCurrentTimeMillis()
* def identificativoDebitore = 'RSSMRA30A01H501I'
* def pendenzaRisposta = read('../msg/pendenza-risposta.json')

Scenario: Posizione con un'unica pendenza in soluzione unica

* def posizioneDebitoria = read('../msg/posizione-unica.json')

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 201
And match responseHeaders['Content-Type'][0] contains 'application/json'
And match response ==
"""
{
	idA2A: '#(idA2A)',
	idPosizioneDebitoria: '#(idA2A + idDominio + codDocumento)',
	idDominio: '#(idDominio)',
	descrizione: '#(posizioneDebitoria.descrizione)',
	debitori: [
		{
			soggetto: '#(posizioneDebitoria.debitori[0].soggetto)',
			opzioniPagamento: [
				{
					tipologia: 'SOLUZIONE_UNICA',
					idOpzionePagamento: '#uuid',
					stato: 'DISPONIBILE',
					sendAbilitato: false,
					pendenze: [ '#(pendenzaRisposta)' ]
				}
			]
		}
	]
}
"""
* def pendenza = response.debitori[0].opzioniPagamento[0].pendenze[0]
And match pendenza contains { idPendenza: '#(codDocumento + "-U")', idTipoPendenza: '#(codEntrataSegreteria)', causale: 'Diritti di segreteria', numeroRata: 1, importo: 100.99 }
And match pendenza.opzionePagamento.idOpzionePagamento == response.debitori[0].opzioniPagamento[0].idOpzionePagamento
And match pendenza.numeroAvviso == '3' + pendenza.iuv
* def posizioneCreata = response

# la lettura restituisce la stessa posizione

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, posizioneCreata.idPosizioneDebitoria
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response == posizioneCreata

Scenario: Posizione con soluzione unica o piano rateale in tre rate

* def posizioneDebitoria = read('../msg/posizione-unica-o-rateale.json')

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 201

* def opzioni = response.debitori[0].opzioniPagamento
And match opzioni == '#[2]'
And match opzioni[0] contains { tipologia: 'SOLUZIONE_UNICA', dataScadenza: '2999-06-16', stato: 'DISPONIBILE' }
And match opzioni[1] contains { tipologia: 'PIANO_RATEALE', dataScadenza: '2999-12-16', stato: 'DISPONIBILE' }
And match each opzioni[1].pendenze == pendenzaRisposta
And match opzioni[1].pendenze[*].numeroRata == [1, 2, 3]
And match opzioni[1].pendenze[*].idPendenza == [ '#(codDocumento + "-R1")', '#(codDocumento + "-R2")', '#(codDocumento + "-R3")' ]
And match opzioni[1].pendenze[*].dataScadenzaAvviso == [ '2999-06-16', '2999-09-16', '2999-12-16' ]
And match opzioni[0].pendenze[0] contains { numeroRata: 1, importo: 300 }
# ogni pendenza ha il proprio avviso
* def avvisi = get opzioni[*].pendenze[*].numeroAvviso
And match karate.distinct(avvisi) == '#[4]'

Scenario: Violazione con pagamento ridotto entro i termini o intero oltre

* def posizioneDebitoria = read('../msg/posizione-unica.json')
* def pendenzaEntro = posizioneDebitoria.debitori[0].opzioniPagamento[0].pendenze[0]
* set pendenzaEntro.idPendenza = codDocumento + '-ENTRO'
* set pendenzaEntro.importo = 70
* set pendenzaEntro.voci[0].importo = 70
* copy pendenzaOltre = pendenzaEntro
* set pendenzaOltre.idPendenza = codDocumento + '-OLTRE'
* set pendenzaOltre.importo = 100
* set pendenzaOltre.voci[0].importo = 100
* set posizioneDebitoria.debitori[0].opzioniPagamento =
"""
[
	{ tipologia: 'SOLUZIONE_UNICA_ENTRO', giorni: 5, pendenze: [ '#(pendenzaEntro)' ] },
	{ tipologia: 'SOLUZIONE_UNICA_OLTRE', giorni: 5, pendenze: [ '#(pendenzaOltre)' ] }
]
"""

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 201
And match response.debitori[0].opzioniPagamento[*].tipologia == [ 'SOLUZIONE_UNICA_ENTRO', 'SOLUZIONE_UNICA_OLTRE' ]
And match response.debitori[0].opzioniPagamento[*].giorni == [ 5, 5 ]
And match response.debitori[0].opzioniPagamento[*].pendenze[0].importo == [ 70, 100 ]

Scenario: Pendenza di tipo DOVUTO

* def posizioneDebitoria = read('../msg/posizione-unica.json')
* def pendenza = posizioneDebitoria.debitori[0].opzioniPagamento[0].pendenze[0]
* set pendenza.idTipoPendenza = codDovuto
* set pendenza.voci[0].codEntrata = codDovuto

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 201
And match response.debitori[0].opzioniPagamento[0].pendenze[0] contains { idTipoPendenza: '#(codDovuto)', stato: 'NON_ESEGUITO' }

Scenario: Voce con dettaglio contabile

* def posizioneDebitoria = read('../msg/posizione-unica.json')
* def voce = posizioneDebitoria.debitori[0].opzioniPagamento[0].pendenze[0].voci[0]
* def dettaglio =
"""
[
	{ tipo: 'CIVILISTICO', annoCompetenza: '2026', codiceUfficio: 'UFF1', conto: 'C1', importo: 50.99 },
	{ tipo: 'INCASSO_TIPICO', annoCompetenza: '2026', tipoIncasso: 'DIRITTI DI SEGRETERIA', emissioneFattura: 'SI', importo: 50 }
]
"""
* set voce.dettaglioContabile = dettaglio

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 201

* def idPendenza = response.debitori[0].opzioniPagamento[0].pendenze[0].idPendenza

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, idPendenza
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.voci[0].dettaglioContabile == dettaglio

@bug @pendenze-api-63
Scenario: Dettaglio contabile INCASSO_TIPICO senza emissione della fattura

# Il contratto dichiara enum [SI, NO]: senza virgolette NO e' il booleano false in YAML.
* def posizioneDebitoria = read('../msg/posizione-unica.json')
* def voce = posizioneDebitoria.debitori[0].opzioniPagamento[0].pendenze[0].voci[0]
* set voce.dettaglioContabile = [ { tipo: 'INCASSO_TIPICO', annoCompetenza: '2026', tipoIncasso: 'DIRITTI DI SEGRETERIA', emissioneFattura: 'NO', importo: 100.99 } ]

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 201
And match response.debitori[0].opzioniPagamento[0].pendenze[0].idPendenza == '#string'

Scenario: Voce con IBAN di accredito e voce di marca da bollo telematica

* def posizioneDebitoria = read('../msg/posizione-unica.json')
* def pendenza = posizioneDebitoria.debitori[0].opzioniPagamento[0].pendenze[0]
* set pendenza.importo = 26.99
* set pendenza.voci =
"""
[
	{ idVocePendenza: '1', importo: 10.99, descrizione: 'Diritti', tipoRiferimento: 'ENTRATA', ibanAccredito: '#(ibanAccredito)', tassonomia: '9/0101108TS/' },
	{ idVocePendenza: '2', importo: 16.00, descrizione: 'Marca da bollo', tipoRiferimento: 'BOLLO', tipoBollo: '01', hashDocumento: 'ZGlnZXN0RG9jdW1lbnRv', provinciaResidenza: 'RM', tassonomia: '9/0101108TS/' }
]
"""

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 201

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, pendenza.idPendenza
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.voci == '#[2]'
And match response.voci[0] contains { idVocePendenza: '1', importo: 10.99, ibanAccredito: '#(ibanAccredito)', tassonomia: '9/0101108TS/', indice: 1 }
And match response.voci[1] contains { idVocePendenza: '2', importo: 16, tipoBollo: '01', hashDocumento: 'ZGlnZXN0RG9jdW1lbnRv', provinciaResidenza: 'RM', indice: 2 }

Scenario: Unita' operativa, data di pubblicazione e numero avviso indicati dal chiamante

# numero avviso con aux digit 3 e codice di segregazione 00 del dominio di test:
# 3 + 00 + riferimento di 13 cifre + check digit (resto della divisione per 93)
* def riferimento = (getCurrentTimeMillis() + '').slice(-13)
* def checkDigit = new java.math.BigInteger('300' + riferimento).mod(new java.math.BigInteger('93')).intValue()
* def numeroAvviso = '300' + riferimento + (checkDigit < 10 ? '0' + checkDigit : '' + checkDigit)
* def dataPubblicazione = java.time.LocalDate.now().plusDays(3).toString()
* def posizioneDebitoria = read('../msg/posizione-unica.json')
* set posizioneDebitoria.idUnitaOperativa = idUnitaOperativa
* set posizioneDebitoria.dataPubblicazione = dataPubblicazione
* set posizioneDebitoria.debitori[0].opzioniPagamento[0].pendenze[0].numeroAvviso = numeroAvviso

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 201
And match response contains { idUnitaOperativa: '#(idUnitaOperativa)', dataPubblicazione: '#(dataPubblicazione)' }
# la posizione non e' ancora pubblicata
And match response.debitori[0].opzioniPagamento[0].pendenze[0] contains { numeroAvviso: '#(numeroAvviso)', stato: 'NON_PUBBLICATA' }

@bug @pendenze-api-60
Scenario: L'header Location della creazione indirizza la posizione creata

* def posizioneDebitoria = read('../msg/posizione-unica.json')

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A
And headers idA2ABasicAutenticationHeader
And request posizioneDebitoria
When method post
Then status 201
And match responseHeaders['Location'][0] == pendenzeV3Baseurl + '/posizioni-debitorie/' + idA2A + '/' + response.idPosizioneDebitoria

Given url responseHeaders['Location'][0]
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
