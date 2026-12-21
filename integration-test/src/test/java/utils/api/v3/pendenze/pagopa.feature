@ignore
Feature: Primitive pagoPA di govpay-pafornode-api per pagare un avviso della v3

# Chiamate dirette al canale Nodo di govpay-pafornode-api (govpay_api_pagopa_url),
# come le farebbe il Nodo dei Pagamenti, senza passare dal simulatore: i test
# dell'API Pendenze v3 controllano cosa vede il Nodo di una posizione e cosa
# resta in GovPay dopo il pagamento. Autenticazione HTTP Basic con il principal
# dell'intermediario (vedi utils/nodo-basic-password-intermediario.feature).
#
# Variabili attese dal chiamante: idDominio, idIntermediario, idStazione, numeroAvviso.
# - @verifica: paVerifyPaymentNotice;
# - @attivazione: paGetPayment, o paGetPaymentV2 con versionePrimitive = 'V2'; importo;
# - @ricevuta: paSendRT, o paSendRTV2 con versionePrimitive = 'V2'; iuv, importo,
#   trasferimenti = [{ importo, idDominio, iban | mbd, tassonomia }], receiptId (facoltativo);
# - @pagamento: le tre primitive in sequenza, ciascuna con esito OK.
# Restituiscono response (XML), esito (outcome) e faultCode; @ricevuta e @pagamento anche receiptId.

Background:

* def pagoPABaseurl = govpay_api_pagopa_url
* def pagopaBasicAutenticationHeader = getBasicAuthenticationHeader( { username: ndpsym_user, password: 'password' } )
* def versionePrimitive = karate.get('versionePrimitive', 'V1')
* def busta =
"""
function(corpo) {
  return '<soapenv:Envelope xmlns:soapenv="http://schemas.xmlsoap.org/soap/envelope/" xmlns:pafn="http://pagopa-api.pagopa.gov.it/pa/paForNode.xsd">'
    + '<soapenv:Body>' + corpo + '</soapenv:Body></soapenv:Envelope>';
}
"""
* def testata = '<idPA>' + idDominio + '</idPA><idBrokerPA>' + idIntermediario + '</idBrokerPA><idStation>' + idStazione + '</idStation>'
* def qrCode = '<qrCode><fiscalCode>' + idDominio + '</fiscalCode><noticeNumber>' + numeroAvviso + '</noticeNumber></qrCode>'
* def importoSoap = function(n) { return new java.math.BigDecimal('' + n).setScale(2).toPlainString() }
* def campoSoap = function(xml, nome) { return karate.xmlPath(xml, "//*[local-name()='" + nome + "']") }
* def campoFacoltativo = function(xml, nome) { var n = karate.xmlPath(xml, "count(//*[local-name()='" + nome + "'])"); return n > 0 ? campoSoap(xml, nome) : null }

@verifica
Scenario: paVerifyPaymentNotice

Given url pagoPABaseurl
And path '/PagamentiTelematiciCCPservice'
And headers pagopaBasicAutenticationHeader
And header Content-Type = 'text/xml'
And request busta('<pafn:paVerifyPaymentNoticeReq>' + testata + qrCode + '</pafn:paVerifyPaymentNoticeReq>')
When method post
Then status 200

* def esito = campoSoap(response, 'outcome')
* def faultCode = campoFacoltativo(response, 'faultCode')

@attivazione
Scenario: paGetPayment

* def elemento = versionePrimitive == 'V2' ? 'paGetPaymentV2Request' : 'paGetPaymentReq'

Given url pagoPABaseurl
And path '/PagamentiTelematiciCCPservice'
And headers pagopaBasicAutenticationHeader
And header Content-Type = 'text/xml'
And request busta('<pafn:' + elemento + '>' + testata + qrCode + '<amount>' + importoSoap(importo) + '</amount></pafn:' + elemento + '>')
When method post
Then status 200

* def esito = campoSoap(response, 'outcome')
* def faultCode = campoFacoltativo(response, 'faultCode')

@ricevuta
Scenario: paSendRT

* def elemento = versionePrimitive == 'V2' ? 'paSendRTV2Request' : 'paSendRTReq'
* def receiptId = karate.get('receiptId', 'RV3' + getCurrentTimeMillis())
* def oggi = java.time.LocalDate.now().toString()
* def trasferimento =
"""
function(t, i) {
  var accredito = t.mbd ? '<MBDAttachment>' + t.mbd + '</MBDAttachment>' : '<IBAN>' + t.iban + '</IBAN>';
  return '<transfer><idTransfer>' + (i + 1) + '</idTransfer><transferAmount>' + importoSoap(t.importo) + '</transferAmount>'
    + '<fiscalCodePA>' + t.idDominio + '</fiscalCodePA>' + accredito
    + '<remittanceInformation>/RFB/' + iuv + '</remittanceInformation><transferCategory>' + t.tassonomia + '</transferCategory></transfer>';
}
"""
* def listaTrasferimenti = karate.map(trasferimenti, trasferimento).join('')
* def costruisciRicevuta =
"""
function() {
  return '<receipt><receiptId>' + receiptId + '</receiptId><noticeNumber>' + numeroAvviso + '</noticeNumber>'
+ '<fiscalCode>' + idDominio + '</fiscalCode><outcome>OK</outcome><creditorReferenceId>' + iuv + '</creditorReferenceId>'
+ '<paymentAmount>' + importoSoap(importo) + '</paymentAmount><description>Pagamento di prova</description>'
+ '<companyName>Ente Creditore Test</companyName>'
+ '<debtor><uniqueIdentifier><entityUniqueIdentifierType>F</entityUniqueIdentifierType>'
+ '<entityUniqueIdentifierValue>RSSMRA30A01H501I</entityUniqueIdentifierValue></uniqueIdentifier><fullName>Mario Rossi</fullName></debtor>'
+ '<transferList>' + listaTrasferimenti + '</transferList>'
+ '<idPSP>GovPAYPsp1</idPSP><pspFiscalCode>22222222222</pspFiscalCode><PSPCompanyName>Banco di Ponzi S.p.A.</PSPCompanyName>'
+ '<idChannel>GovPAYPsp1_PO</idChannel><channelDescription>PO</channelDescription><paymentMethod>bancomat</paymentMethod>'
+ '<fee>1.00</fee><paymentDateTime>' + oggi + 'T10:00:00</paymentDateTime><applicationDate>' + oggi + '</applicationDate>'
+ '<transferDate>' + oggi + '</transferDate></receipt>';
}
"""
* def ricevuta = costruisciRicevuta()

Given url pagoPABaseurl
And path '/PagamentiTelematiciCCPservice'
And headers pagopaBasicAutenticationHeader
And header Content-Type = 'text/xml'
And request busta('<pafn:' + elemento + '>' + testata + ricevuta + '</pafn:' + elemento + '>')
When method post
Then status 200

* def esito = campoSoap(response, 'outcome')
* def faultCode = campoFacoltativo(response, 'faultCode')

@pagamento
Scenario: Verifica, attivazione e ricevuta

* def verifica = call read('classpath:utils/api/v3/pendenze/pagopa.feature@verifica')
* match verifica.esito == 'OK'
* def attivazione = call read('classpath:utils/api/v3/pendenze/pagopa.feature@attivazione')
* match attivazione.esito == 'OK'
* def inviata = call read('classpath:utils/api/v3/pendenze/pagopa.feature@ricevuta')
* match inviata.esito == 'OK'
* def receiptId = inviata.receiptId
* def response = inviata.response
* def esito = inviata.esito
* def faultCode = inviata.faultCode
