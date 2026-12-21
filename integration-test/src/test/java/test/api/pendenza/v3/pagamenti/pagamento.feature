Feature: Pagamento delle posizioni debitorie e ricevute

# Il pagamento passa dalle primitive pagoPA di govpay-pafornode-api, chiamate
# direttamente (utils/api/v3/pendenze/pagopa.feature). Le voci sono di tipo ENTRATA,
# con IBAN e tassonomia propri: per le voci RIFERIMENTO_ENTRATA vedi lo scenario @bug.

Background:

* callonce read('classpath:utils/common-utils.feature')
* callonce read('classpath:configurazione/v1/anagrafica.feature')
* callonce read('classpath:configurazione/v1/anagrafica_estesa.feature')

* def pendenzeV3Baseurl = getGovPayApiBaseUrl({api: 'pendenze', versione: 'v3', autenticazione: 'basic'})
* def codDocumento = 'V3-' + getCurrentTimeMillis()
* def identificativoDebitore = 'RSSMRA30A01H501I'
* def tassonomia = '9/0101108TS/'
* def oggi = java.time.LocalDate.now().toString()
* def pagopa = 'classpath:utils/api/v3/pendenze/pagopa.feature'
* def campoSoap = function(xml, nome) { return karate.xmlPath(xml, "//*[local-name()='" + nome + "']") }
* def contaSoap = function(xml, nome) { return karate.xmlPath(xml, "count(//*[local-name()='" + nome + "'])") }
* def voceEntrata = function(v) { return { idVocePendenza: v.idVocePendenza, importo: v.importo, descrizione: v.descrizione, tipoRiferimento: 'ENTRATA', ibanAccredito: ibanAccredito, tassonomia: tassonomia } }
# Sostituisce tutte le voci RIFERIMENTO_ENTRATA dei modelli con voci ENTRATA
* def conVociEntrata =
"""
function(posizione) {
  var p = JSON.parse(JSON.stringify(posizione));
  p.debitori.forEach(function(d) {
    d.opzioniPagamento.forEach(function(o) {
      o.pendenze.forEach(function(pd) { pd.voci = pd.voci.map(voceEntrata); });
    });
  });
  return p;
}
"""
* def posizioneDebitoria = conVociEntrata(read('../posizioni-debitorie/msg/posizione-unica.json'))

Scenario: Pagamento della soluzione unica, stato della pendenza e ricevuta

* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* def pendenza = creata.response.debitori[0].opzioniPagamento[0].pendenze[0]
* def trasferimenti = [ { importo: 100.99, idDominio: '#(idDominio)', iban: '#(ibanAccredito)', tassonomia: '#(tassonomia)' } ]
* def pagamento = call read(pagopa + '@pagamento') { numeroAvviso: '#(pendenza.numeroAvviso)', iuv: '#(pendenza.iuv)', importo: 100.99, trasferimenti: '#(trasferimenti)' }
* def receiptId = pagamento.receiptId

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, pendenza.idPendenza
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response contains { stato: 'ESEGUITO', dataPagamento: '#(oggi)' }
And match response.opzionePagamento.stato == 'ATTIVATA'
And match response.voci[0].stato == 'ESEGUITO'

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.debitori[0].opzioniPagamento[0].stato == 'ATTIVATA'
And match response.debitori[0].opzioniPagamento[0].pendenze[0] contains { stato: 'ESEGUITO', dataPagamento: '#(oggi)' }

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, pendenza.idPendenza, 'ricevute'
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response == { results: [ { iur: '#(receiptId)', tipo: 'ctReceipt', data: '#string' } ], pagination: { offset: 0, limit: 25, hasNextPage: false } }

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, pendenza.idPendenza, 'ricevute', receiptId
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response contains
"""
{
	tipo: 'ctReceipt',
	receiptId: '#(receiptId)',
	noticeNumber: '#(pendenza.numeroAvviso)',
	fiscalCode: '#(idDominio)',
	outcome: 'OK',
	creditorReferenceId: '#(pendenza.iuv)',
	paymentAmount: 100.99,
	companyName: 'Ente Creditore Test',
	idPSP: 'GovPAYPsp1',
	PSPCompanyName: 'Banco di Ponzi S.p.A.',
	idChannel: 'GovPAYPsp1_PO',
	paymentMethod: 'bancomat',
	fee: 1.00,
	applicationDate: '#(oggi)'
}
"""
And match response.debtor == { uniqueIdentifier: { entityUniqueIdentifierType: 'F', entityUniqueIdentifierValue: '#(identificativoDebitore)' }, fullName: 'Mario Rossi' }
And match response.transferList == '#[1]'
And match response.transferList[0] contains { idTransfer: '1', transferAmount: 100.99, fiscalCodePA: '#(idDominio)', IBAN: '#(ibanAccredito)', transferCategory: '#(tassonomia)' }

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, pendenza.idPendenza, 'ricevute', receiptId, 'stampa'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/pdf'
When method get
Then status 200
And match responseHeaders['Content-Type'][0] contains 'application/pdf'
And match responseHeaders['Content-Disposition'][0] contains receiptId + '.pdf'
And assert responseBytes.length > 1000

Scenario: Operazioni su una pendenza pagata

* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* def pendenza = creata.response.debitori[0].opzioniPagamento[0].pendenze[0]
* def idOpzione = creata.response.debitori[0].opzioniPagamento[0].idOpzionePagamento
* def trasferimenti = [ { importo: 100.99, idDominio: '#(idDominio)', iban: '#(ibanAccredito)', tassonomia: '#(tassonomia)' } ]
* def pagamento = call read(pagopa + '@pagamento') { numeroAvviso: '#(pendenza.numeroAvviso)', iuv: '#(pendenza.iuv)', importo: 100.99, trasferimenti: '#(trasferimenti)' }
* def receiptId = pagamento.receiptId

# Il Nodo non puo' piu' pagare l'avviso
* def verifica = call read(pagopa + '@verifica') { numeroAvviso: '#(pendenza.numeroAvviso)' }
* match verifica.esito == 'KO'
* match verifica.faultCode == 'PAA_PAGAMENTO_DUPLICATO'
* def attivazione = call read(pagopa + '@attivazione') { numeroAvviso: '#(pendenza.numeroAvviso)', importo: 100.99 }
* match attivazione.faultCode == 'PAA_PAGAMENTO_DUPLICATO'

* def pendenzaPut = { idPendenza: '#(pendenza.idPendenza)', idTipoPendenza: '#(codEntrataSegreteria)', importo: 100.99, voci: '#(posizioneDebitoria.debitori[0].opzioniPagamento[0].pendenze[0].voci)' }

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, pendenza.idPendenza
And headers idA2ABasicAutenticationHeader
And request pendenzaPut
When method put
Then status 409
And match response.detail == "la pendenza [" + pendenza.idPendenza + "] e' ESEGUITO: puo' essere aggiornata solo se NON_ESEGUITO o ANNULLATO"

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria, 'opzioni-pagamento', idOpzione
And headers idA2ABasicAutenticationHeader
And header Content-Type = 'application/json-patch+json'
And request [ { op: 'replace', path: '/stato', value: 'ANNULLATA' } ]
When method patch
Then status 409
And match response.detail == "l'opzione di pagamento [" + idOpzione + "] e' ATTIVATA: corrisponde a un pagamento gia' eseguito, non puo' essere annullata"

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria, 'stampa'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/pdf'
When method post
Then status 422
And match response.detail contains 'Non sono state trovate opzioni di pagamento con rate pagabili'

# La descrizione della posizione resta modificabile
Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria
And headers idA2ABasicAutenticationHeader
And header Content-Type = 'application/json-patch+json'
And request [ { op: 'replace', path: '/descrizione', value: 'Descrizione dopo il pagamento' } ]
When method patch
Then status 200

Scenario: Ricevute di una pendenza pagata, richieste non valide

* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* def pendenza = creata.response.debitori[0].opzioniPagamento[0].pendenze[0]
* def trasferimenti = [ { importo: 100.99, idDominio: '#(idDominio)', iban: '#(ibanAccredito)', tassonomia: '#(tassonomia)' } ]
* def pagamento = call read(pagopa + '@pagamento') { numeroAvviso: '#(pendenza.numeroAvviso)', iuv: '#(pendenza.iuv)', importo: 100.99, trasferimenti: '#(trasferimenti)' }
* def receiptId = pagamento.receiptId
* def problemaAltraApplicazione = "l'applicazione autenticata [" + idA2A2 + "] non corrisponde a idA2A [" + idA2A + "]"

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, pendenza.idPendenza, 'ricevute'
And headers idA2A2BasicAutenticationHeader
When method get
Then status 403
And match response.detail == problemaAltraApplicazione

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, pendenza.idPendenza, 'ricevute', receiptId
And headers idA2A2BasicAutenticationHeader
When method get
Then status 403
And match response.detail == problemaAltraApplicazione

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, pendenza.idPendenza, 'ricevute', receiptId, 'stampa'
And headers idA2A2BasicAutenticationHeader
And header Accept = 'application/pdf'
When method get
Then status 403
And match response.detail == problemaAltraApplicazione

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, pendenza.idPendenza, 'ricevute', receiptId, 'stampa'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/json'
When method get
Then status 406

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, pendenza.idPendenza, 'ricevute', 'IUR_INESISTENTE'
And headers idA2ABasicAutenticationHeader
When method get
Then status 404
And match response.detail == 'nessuna ricevuta con iur [IUR_INESISTENTE] per idPendenza [' + pendenza.idPendenza + ']'

Scenario: Pagamento di una rata: la soluzione unica alternativa viene annullata

* def posizioneDebitoria = conVociEntrata(read('../posizioni-debitorie/msg/posizione-unica-o-rateale.json'))
* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* def unica = creata.response.debitori[0].opzioniPagamento[0]
* def piano = creata.response.debitori[0].opzioniPagamento[1]
* def rata1 = piano.pendenze[0]
* def trasferimenti = [ { importo: 100, idDominio: '#(idDominio)', iban: '#(ibanAccredito)', tassonomia: '#(tassonomia)' } ]
* def pagamento = call read(pagopa + '@pagamento') { numeroAvviso: '#(rata1.numeroAvviso)', iuv: '#(rata1.iuv)', importo: 100, trasferimenti: '#(trasferimenti)' }

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.debitori[0].opzioniPagamento[0] contains { tipologia: 'SOLUZIONE_UNICA', stato: 'ANNULLATA' }
And match response.debitori[0].opzioniPagamento[0].pendenze[0].stato == 'ANNULLATO'
And match response.debitori[0].opzioniPagamento[1] contains { tipologia: 'PIANO_RATEALE', stato: 'ATTIVATA' }
And match response.debitori[0].opzioniPagamento[1].pendenze[*].stato == [ 'ESEGUITO', 'NON_ESEGUITO', 'NON_ESEGUITO' ]

# La soluzione unica non e' piu' pagabile, le altre rate si'
* def verifica = call read(pagopa + '@verifica') { numeroAvviso: '#(unica.pendenze[0].numeroAvviso)' }
* match verifica.faultCode == 'PAA_PAGAMENTO_ANNULLATO'
* def verifica = call read(pagopa + '@verifica') { numeroAvviso: '#(piano.pendenze[1].numeroAvviso)' }
* match verifica.esito == 'OK'

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria, 'opzioni-pagamento', unica.idOpzionePagamento
And headers idA2ABasicAutenticationHeader
And header Content-Type = 'application/json-patch+json'
And request [ { op: 'replace', path: '/stato', value: 'DISPONIBILE' } ]
When method patch
Then status 409
And match response.detail == "l'opzione di pagamento [" + unica.idOpzionePagamento + "] non puo' essere ripristinata: un'altra opzione della stessa posizione e' ATTIVATA (pagamento gia' eseguito tramite un'alternativa)"

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria, 'opzioni-pagamento', piano.idOpzionePagamento
And headers idA2ABasicAutenticationHeader
And header Content-Type = 'application/json-patch+json'
And request [ { op: 'replace', path: '/stato', value: 'ANNULLATA' } ]
When method patch
Then status 409

# Restano da pagare le rate 2 e 3: l'avviso della posizione si stampa ancora
Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria, 'stampa'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/pdf'
When method post
Then status 200

Scenario: Marca da bollo telematica: paGetPaymentV2 e ricevuta ctReceiptV2

* def pendenza = posizioneDebitoria.debitori[0].opzioniPagamento[0].pendenze[0]
* set pendenza.importo = 26.99
* set pendenza.voci =
"""
[
	{ idVocePendenza: '1', importo: 10.99, descrizione: 'Diritti', tipoRiferimento: 'ENTRATA', ibanAccredito: '#(ibanAccredito)', tassonomia: '#(tassonomia)' },
	{ idVocePendenza: '2', importo: 16.00, descrizione: 'Marca da bollo', tipoRiferimento: 'BOLLO', tipoBollo: '01', hashDocumento: 'ZGlnZXN0RG9jdW1lbnRv', provinciaResidenza: 'RM', tassonomia: '#(tassonomia)' }
]
"""
* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* def pendenza = creata.response.debitori[0].opzioniPagamento[0].pendenze[0]

# La paGetPayment (V1) non ammette la marca da bollo
* def attivazione = call read(pagopa + '@attivazione') { numeroAvviso: '#(pendenza.numeroAvviso)', importo: 26.99 }
* match attivazione.esito == 'KO'
* match attivazione.faultCode == 'PAA_SEMANTICA'

* def attivazione = call read(pagopa + '@attivazione') { numeroAvviso: '#(pendenza.numeroAvviso)', importo: 26.99, versionePrimitive: 'V2' }
* match attivazione.esito == 'OK'
* def risposta = attivazione.response
* match contaSoap(risposta, 'transfer') == 2
* match campoSoap(risposta, 'IBAN') == ibanAccredito
* match campoSoap(risposta, 'hashDocumento') == 'ZGlnZXN0RG9jdW1lbnRv'
* match campoSoap(risposta, 'tipoBollo') == '01'
* match campoSoap(risposta, 'provinciaResidenza') == 'RM'
* match campoSoap(risposta, 'transferCategory') == [ '#(tassonomia)', '#(tassonomia)' ]

* def mbd = 'UEQ5NGJXd2dkbVZ5YzJsdmJqMGlNUzR3SWlCbGJtTnZaR2x1WnowaVZWUkdMVGdpUHo0PQ=='
* def trasferimenti =
"""
[
	{ importo: 10.99, idDominio: '#(idDominio)', iban: '#(ibanAccredito)', tassonomia: '#(tassonomia)' },
	{ importo: 16.00, idDominio: '#(idDominio)', mbd: '#(mbd)', tassonomia: '#(tassonomia)' }
]
"""
* def ricevuta = call read(pagopa + '@ricevuta') { numeroAvviso: '#(pendenza.numeroAvviso)', iuv: '#(pendenza.iuv)', importo: 26.99, trasferimenti: '#(trasferimenti)', versionePrimitive: 'V2' }
* match ricevuta.esito == 'OK'

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, pendenza.idPendenza
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.stato == 'ESEGUITO'
And match response.voci[*].stato == [ 'ESEGUITO', 'ESEGUITO' ]

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, pendenza.idPendenza, 'ricevute', ricevuta.receiptId
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response contains { tipo: 'ctReceiptV2', receiptId: '#(ricevuta.receiptId)', paymentAmount: 26.99 }
And match response.transferList[0] contains { idTransfer: '1', transferAmount: 10.99, IBAN: '#(ibanAccredito)' }
And match response.transferList[1] contains { idTransfer: '2', transferAmount: 16.00, MBDAttachment: '#(mbd)' }

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, pendenza.idPendenza, 'ricevute', ricevuta.receiptId, 'stampa'
And headers idA2ABasicAutenticationHeader
And header Accept = 'application/pdf'
When method get
Then status 200
And assert responseBytes.length > 1000

Scenario: Pendenza multibeneficiario: un transfer per ciascun dominio

* def pendenza = posizioneDebitoria.debitori[0].opzioniPagamento[0].pendenze[0]
* set pendenza.importo = 15.50
* set pendenza.voci =
"""
[
	{ idVocePendenza: '1', importo: 10.00, descrizione: 'Quota ente 1', tipoRiferimento: 'ENTRATA', ibanAccredito: '#(ibanAccredito)', tassonomia: '#(tassonomia)' },
	{ idVocePendenza: '2', importo: 5.50, descrizione: 'Quota ente 2', tipoRiferimento: 'ENTRATA', idDominio: '#(idDominio_2)', ibanAccredito: '#(ibanAccredito_2)', tassonomia: '#(tassonomia)' }
]
"""
* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* def pendenza = creata.response.debitori[0].opzioniPagamento[0].pendenze[0]

* def attivazione = call read(pagopa + '@attivazione') { numeroAvviso: '#(pendenza.numeroAvviso)', importo: 15.50, versionePrimitive: 'V2' }
* match attivazione.esito == 'OK'
* match campoSoap(attivazione.response, 'fiscalCodePA') == [ '#(idDominio)', '#(idDominio_2)' ]
* match campoSoap(attivazione.response, 'IBAN') == [ '#(ibanAccredito)', '#(ibanAccredito_2)' ]
* match campoSoap(attivazione.response, 'transferAmount') == [ '10.00', '5.50' ]

* def trasferimenti =
"""
[
	{ importo: 10.00, idDominio: '#(idDominio)', iban: '#(ibanAccredito)', tassonomia: '#(tassonomia)' },
	{ importo: 5.50, idDominio: '#(idDominio_2)', iban: '#(ibanAccredito_2)', tassonomia: '#(tassonomia)' }
]
"""
* def ricevuta = call read(pagopa + '@ricevuta') { numeroAvviso: '#(pendenza.numeroAvviso)', iuv: '#(pendenza.iuv)', importo: 15.50, trasferimenti: '#(trasferimenti)', versionePrimitive: 'V2' }
* match ricevuta.esito == 'OK'

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, pendenza.idPendenza
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.stato == 'ESEGUITO'
And match response.voci[*].idDominio == [ '#(idDominio)', '#(idDominio_2)' ]
And match response.voci[*].stato == [ 'ESEGUITO', 'ESEGUITO' ]

Scenario: Dettaglio contabile della voce nei metadati del transfer

* def voce = posizioneDebitoria.debitori[0].opzioniPagamento[0].pendenze[0].voci[0]
* set voce.dettaglioContabile = [ { tipo: 'CORRISPETTIVO_DL118', annoCompetenza: '2026', capitolo: '1234', importo: 100.99 } ]
* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* def pendenza = creata.response.debitori[0].opzioniPagamento[0].pendenze[0]

Given url pendenzeV3Baseurl
And path '/pendenze', idA2A, pendenza.idPendenza
And headers idA2ABasicAutenticationHeader
When method get
Then status 200
And match response.voci[0].dettaglioContabile == [ { tipo: 'CORRISPETTIVO_DL118', annoCompetenza: '2026', capitolo: '1234', importo: 100.99 } ]

* def attivazione = call read(pagopa + '@attivazione') { numeroAvviso: '#(pendenza.numeroAvviso)', importo: 100.99, versionePrimitive: 'V2' }
* match attivazione.esito == 'OK'
* match campoSoap(attivazione.response, 'key') == [ 'RC_AC', 'RC_CAP', 'RC_IMP' ]
* match campoSoap(attivazione.response, 'value') == [ '2026', '1234', '10099' ]

# La paGetPayment (V1) non riporta i metadati
* def attivazione = call read(pagopa + '@attivazione') { numeroAvviso: '#(pendenza.numeroAvviso)', importo: 100.99 }
* match attivazione.esito == 'OK'
* match contaSoap(attivazione.response, 'metadata') == 0

Scenario: Posizione annullata: il Nodo riceve PAA_PAGAMENTO_ANNULLATO

* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* def opzione = creata.response.debitori[0].opzioniPagamento[0]

Given url pendenzeV3Baseurl
And path '/posizioni-debitorie', idA2A, creata.idPosizioneDebitoria, 'opzioni-pagamento', opzione.idOpzionePagamento
And headers idA2ABasicAutenticationHeader
And header Content-Type = 'application/json-patch+json'
And request [ { op: 'replace', path: '/stato', value: 'ANNULLATA' } ]
When method patch
Then status 200

* def verifica = call read(pagopa + '@verifica') { numeroAvviso: '#(opzione.pendenze[0].numeroAvviso)' }
* match verifica.esito == 'KO'
* match verifica.faultCode == 'PAA_PAGAMENTO_ANNULLATO'
* def attivazione = call read(pagopa + '@attivazione') { numeroAvviso: '#(opzione.pendenze[0].numeroAvviso)', importo: 100.99 }
* match attivazione.faultCode == 'PAA_PAGAMENTO_ANNULLATO'

Scenario: Posizione non ancora pubblicata: il Nodo non la trova

* set posizioneDebitoria.dataPubblicazione = java.time.LocalDate.now().plusDays(3).toString()
* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* def pendenza = creata.response.debitori[0].opzioniPagamento[0].pendenze[0]
* match pendenza.stato == 'NON_PUBBLICATA'

* def verifica = call read(pagopa + '@verifica') { numeroAvviso: '#(pendenza.numeroAvviso)' }
* match verifica.esito == 'KO'
* match verifica.faultCode == 'PAA_PAGAMENTO_SCONOSCIUTO'

Scenario: Opzione di pagamento scaduta: il Nodo riceve PAA_PAGAMENTO_SCADUTO

* set posizioneDebitoria.debitori[0].opzioniPagamento[0].dataScadenza = '2020-01-01'
* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* def pendenza = creata.response.debitori[0].opzioniPagamento[0].pendenze[0]

* def verifica = call read(pagopa + '@verifica') { numeroAvviso: '#(pendenza.numeroAvviso)' }
* match verifica.esito == 'KO'
* match verifica.faultCode == 'PAA_PAGAMENTO_SCADUTO'
* def attivazione = call read(pagopa + '@attivazione') { numeroAvviso: '#(pendenza.numeroAvviso)', importo: 100.99 }
* match attivazione.faultCode == 'PAA_PAGAMENTO_SCADUTO'

Scenario: Avviso inesistente: il Nodo riceve PAA_PAGAMENTO_SCONOSCIUTO

# Riferimento 9999999999999 (mai generato dalla testsuite) con il check digit corretto
# per auxDigit 3 e codice di segregazione 00: 3009999999999999 mod 93 = 42
* def verifica = call read(pagopa + '@verifica') { numeroAvviso: '300999999999999942' }
* match verifica.esito == 'KO'
* match verifica.faultCode == 'PAA_PAGAMENTO_SCONOSCIUTO'

@bug @pafornode-api-38
Scenario: Voce riferita a un'entrata del dominio senza contabilita' propria

# L'entrata del dominio eredita tipo e codice contabilita' dall'entrata (tipo tributo),
# come fa il core: la transferCategory e' 9/SEGRETERIA (tipoContabilita ALTRO).
* def posizioneDebitoria = read('../posizioni-debitorie/msg/posizione-unica.json')
* def creata = call read('classpath:utils/api/v3/pendenze/posizione-debitoria-post.feature')
* def pendenza = creata.response.debitori[0].opzioniPagamento[0].pendenze[0]

* def attivazione = call read(pagopa + '@attivazione') { numeroAvviso: '#(pendenza.numeroAvviso)', importo: 100.99 }
* match attivazione.esito == 'OK'
* match campoSoap(attivazione.response, 'transferCategory') == '9/' + codEntrataSegreteria
