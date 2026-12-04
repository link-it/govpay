Feature: Recupero RT

Background:

* callonce read('classpath:utils/common-utils.feature')
* callonce read('classpath:configurazione/v1/anagrafica.feature')

* def idPendenza = getCurrentTimeMillis()
* def backofficeBaseurl = getGovPayApiBaseUrl({api: 'backoffice', versione: 'v1', autenticazione: 'basic'})
* def basicAutenticationHeader = getBasicAuthenticationHeader( { username: idA2A, password: pwdA2A } )

* def tipoRicevuta = "R01"
* def riversamentoCumulativo = "true"
* def inviaRicevuta = 'false'

* configure followRedirects = false
* def esitoVerifyPayment = read('classpath:test/workflow/modellounico/v1/msg/verifyPayment-response-ok.json')
* def esitoGetPayment = read('classpath:test/workflow/modellounico/v1/msg/getPayment-response-ok.json')

# Configurazione Dominio 4 Il simulatore non invia la ricevuta per i pagamenti di questo EC ma devono essere recuperate

* callonce read('classpath:configurazione/v1/anagrafica_dominio4.feature')

# Configurazione intermediario al recuperoRT
* def intermediario = read('classpath:test/api/backoffice/v1/intermediari/put/msg/intermediario-recuperoRT.json')

Given url backofficeBaseurl
And path 'intermediari', idIntermediario
And headers gpAdminBasicAutenticationHeader
And request intermediario
When method put
Then assert responseStatus == 200 || responseStatus == 201

* call read('classpath:configurazione/v1/operazioni-resetCacheConSleep.feature')

@ModelloUnicoV2
Scenario: Ricevuta per una transazione SANP 2.4.0 V2

# Configurazione dell'applicazione

* print '[RecuperoRT-V2] Inizio configurazione applicazione'

* def applicazione = read('classpath:configurazione/v1/msg/applicazione.json')
* set applicazione.servizioIntegrazione.url = ente_api_url + '/v2'
* set applicazione.servizioIntegrazione.versioneApi = 'REST v1'

* def basicAutenticationHeader = getBasicAuthenticationHeader( { username: govpay_backoffice_user, password: govpay_backoffice_password } )

Given url backofficeBaseurl
And path 'applicazioni', idA2A
And headers gpAdminBasicAutenticationHeader
And request applicazione
When method put
Then assert responseStatus == 200 || responseStatus == 201

* print '[RecuperoRT-V2] Fine configurazione applicazione'

* call read('classpath:configurazione/v1/operazioni-resetCacheConSleep.feature')

* def idDominio = idDominio_4
* def versionePagamento = 3

* def dataRptStart = getDateTime()
* def idPendenza = getCurrentTimeMillis()
* def pendenzaPut = read('classpath:test/api/pendenza/v2/pendenze/put/msg/pendenza-put_monovoce_riferimento.json')

* print '[RecuperoRT-V2] Inizio caricamento avviso, idPendenza:', idPendenza
* call read('classpath:utils/pa-carica-avviso.feature')
* def responsePut = response
* def numeroAvviso = response.numeroAvviso
* def iuv = getIuvFromNumeroAvviso(numeroAvviso)
* def importo = pendenzaPut.importo
* def ccp = numeroAvviso
* print '[RecuperoRT-V2] Fine caricamento avviso, numeroAvviso:', numeroAvviso, 'iuv:', iuv

Given url backofficeBaseurl
And path '/pendenze', idA2A, idPendenza
And headers gpAdminBasicAutenticationHeader
When method get
Then status 200
And match response == read('classpath:test/api/backoffice/v1/pendenze/put/msg/pendenza-get.json')

* match response.numeroAvviso == responsePut.numeroAvviso
* match response.stato == 'NON_ESEGUITA'
* match response.voci == '#[1]'
* match response.voci[0].indice == 1
* match response.voci[0].stato == 'Non eseguito'

* print '[RecuperoRT-V2] Inizio verifica pagamento (paVerifyPaymentNotice)'
* call read('classpath:utils/psp-paVerifyPaymentNotice.feature')
* print '[RecuperoRT-V2] Fine verifica pagamento, ccp:', ccp

# Attivo il pagamento

* print '[RecuperoRT-V2] Inizio attivazione pagamento (paGetPayment)'
* def idCart = getCurrentTimeMillis()
* call read('classpath:utils/psp-paGetPaymentV2.feature')
* print '[RecuperoRT-V2] Fine attivazione pagamento'
# * match response.dati == esitoGetPayment

# Verifico la notifica di attivazione

* print '[RecuperoRT-V2] Inizio verifica notifica di attivazione'
* def ccp = numeroAvviso
* call read('classpath:utils/pa-notifica-attivazione.feature')
* print '[RecuperoRT-V2] Fine verifica notifica di attivazione'
# * match response == read('classpath:test/workflow/modellounico/v1/msg/notifica-attivazione.json')

# Il simulatore non manda la ricevuta. Genero FR

* print '[RecuperoRT-V2] Attesa prima di generare le rendicontazioni...'
* call sleep 60000

* print '[RecuperoRT-V2] Inizio generazione rendicontazioni sul simulatore NdP'
* call read('classpath:utils/nodo-genera-rendicontazioni.feature')
* print '[RecuperoRT-V2] Fine generazione rendicontazioni sul simulatore NdP'

* print '[RecuperoRT-V2] Attesa prima di acquisire le rendicontazioni...'
* call sleep 60000

* print '[RecuperoRT-V2] Inizio acquisizione rendicontazioni'
* call read('classpath:utils/govpay-op-acquisisci-rendicontazioni.feature')
* print '[RecuperoRT-V2] Fine acquisizione rendicontazioni'

# Sleep per attendere acquisizione FR

* print '[RecuperoRT-V2] Attesa completamento acquisizione FR...'
* call sleep 60000

# Esecuzione del batch di recupero RT

* print '[RecuperoRT-V2] Inizio batch recupero RT'
* call read('classpath:utils/govpay-op-recupero-rt.feature')
* print '[RecuperoRT-V2] Fine batch recupero RT'

# Sleep per attendere esecuzione batch

* print '[RecuperoRT-V2] Attesa completamento batch recupero RT...'
* call sleep 60000

* def dataRptEnd2 = getDateTime()

* print '[RecuperoRT-V2] Inizio verifica RPP con retry'
* configure retry = { count: 30, interval: 20000 }

Given url backofficeBaseurl
And path '/rpp'
And param esito = 'ESEGUITO'
And param idPendenza = idPendenza
And headers gpAdminBasicAutenticationHeader
And retry until response.numRisultati == 1
When method get
Then status 200
And match response ==
"""
{
	numRisultati: 1, maxRisultati: '##number',
	numPagine: 1,
	risultatiPerPagina: 25,
	pagina: 1,
	prossimiRisultati: '##null',
	risultati: '#[1]'
}
"""
And match response.risultati[0].pendenza.idPendenza == '#(""+idPendenza)'
And match response.risultati[0].rt == '#notnull'
And match response.risultati[0].rpt.versioneOggetto == '#notpresent'
And match response.risultati[0].rt.versioneOggetto == '#notpresent'

* print '[RecuperoRT-V2] Fine verifica RPP'

* def idDominioDet = response.risultati[0].rt.fiscalCode
* def iuvDet = response.risultati[0].rpt.creditorReferenceId
* def ccpDet = response.risultati[0].rt.receiptId

# dettaglio rpp

* print '[RecuperoRT-V2] Inizio verifica dettaglio RPP'

Given url backofficeBaseurl
And path '/rpp', idDominioDet, iuvDet, ccpDet
And headers gpAdminBasicAutenticationHeader
When method get
Then status 200
And match response.pendenza.idPendenza == '#(""+idPendenza)'
And match response.rt == '#notnull'
And match response.rpt.versioneOggetto == '#notpresent'
And match response.rt.versioneOggetto == '#notpresent'

* print '[RecuperoRT-V2] Fine verifica dettaglio RPP'

# gde

* print '[RecuperoRT-V2] Inizio verifica GDE'

Given url backofficeBaseurl
And path '/eventi'
And param idDminio = idDominio
And param iuv = iuv
And param tipoEvento = 'getOrganizationReceiptIuvIur'
And param messaggi = true
And headers gpAdminBasicAutenticationHeader
When method get
Then status 200
And match response == 
"""
{
	numRisultati: '#number', maxRisultati: '##number',
	numPagine: '#number',
	risultatiPerPagina: 25,
	pagina: 1,
	prossimiRisultati: '#ignore',
	risultati: '#array'
}
"""
# idA2A e idPendenza sono valorizzati dal batch RT su tutti gli eventi del
# recupero da ottobre 2026 (govpay-rt-batch, "GDE: valorizzati idPendenza e
# idA2A negli eventi del recupero RT"): prima non lo erano mai, e questo blocco
# li attendeva nulli. Sono cod_applicazione e cod_versamento_ente, quindi qui
# si verificano con i valori veri invece di ignorarli.
And match response.risultati[0] ==
"""
{  
	"id": "#notnull",
	"idDominio":"#(idDominio)",
	"iuv":"#ignore",
	"ccp":"#ignore",
	"idA2A": "#(idA2A)",
	"idPendenza": "#(idPendenza + '')",
	"componente": "API_PAGOPA",
	"categoriaEvento": "INTERFACCIA",
	"ruolo": "CLIENT",
	"tipoEvento": "getOrganizationReceiptIuvIur",
	"sottotipoEvento": "##null",
	"esito": "OK",
	"sottotipoEsito": "##null",
	"dettaglioEsito": "##null",
	"dataEvento": "#notnull",
	"durataEvento": "#notnull",
	"datiPagoPA" : "##null",
	"clusterId" : "#notnull",
	"transactionId" : "#notnull",
	"parametriRichiesta": {
		"dataOraRichiesta":"#regex \\d\\d\\d\\d-\\d\\d-\\d\\dT\\d\\d:\\d\\d:\\d\\d\\.\\d\\d\\d",
		"url": "#notnull",
		"method": "GET",
		"headers": "#array",
		"payload": "##null"
	},
	"parametriRisposta": {
		"dataOraRisposta":"#regex \\d\\d\\d\\d-\\d\\d-\\d\\dT\\d\\d:\\d\\d:\\d\\d\\.\\d\\d\\d",
		"status": 200,
		"headers": "#array",
		"payload": "#notnull"
	}
}
"""
And match response.risultati[0].parametriRichiesta.url == ndpsym_docker_base_url + '/pagopa/rs/bizEvents/organizations/' + idDominio_4 + '/receipts/' + ccpDet + '/paymentoptions/' + iuvDet

@ModelloUnico
Scenario: Ricevuta per una transazione SANP 2.4.0

# Configurazione dell'applicazione

* print '[RecuperoRT-MU] Inizio configurazione applicazione'

* def applicazione = read('classpath:configurazione/v1/msg/applicazione.json')
* set applicazione.servizioIntegrazione.url = ente_api_url + '/v2'
* set applicazione.servizioIntegrazione.versioneApi = 'REST v1'

* def basicAutenticationHeader = getBasicAuthenticationHeader( { username: govpay_backoffice_user, password: govpay_backoffice_password } )

Given url backofficeBaseurl
And path 'applicazioni', idA2A
And headers gpAdminBasicAutenticationHeader
And request applicazione
When method put
Then assert responseStatus == 200 || responseStatus == 201

* print '[RecuperoRT-MU] Fine configurazione applicazione'

* call read('classpath:configurazione/v1/operazioni-resetCacheConSleep.feature')

* def idDominio = idDominio_4

* def dataRptStart = getDateTime()
* def idPendenza = getCurrentTimeMillis()
* def pendenzaPut = read('classpath:test/api/pendenza/v2/pendenze/put/msg/pendenza-put_monovoce_riferimento.json')

* print '[RecuperoRT-MU] Inizio caricamento avviso, idPendenza:', idPendenza
* call read('classpath:utils/pa-carica-avviso.feature')
* def responsePut = response
* def numeroAvviso = response.numeroAvviso
* def iuv = getIuvFromNumeroAvviso(numeroAvviso)
* def importo = pendenzaPut.importo
* def ccp = numeroAvviso
* print '[RecuperoRT-MU] Fine caricamento avviso, numeroAvviso:', numeroAvviso, 'iuv:', iuv

Given url backofficeBaseurl
And path '/pendenze', idA2A, idPendenza
And headers gpAdminBasicAutenticationHeader
When method get
Then status 200
And match response == read('classpath:test/api/backoffice/v1/pendenze/put/msg/pendenza-get.json')

* match response.numeroAvviso == responsePut.numeroAvviso
* match response.stato == 'NON_ESEGUITA'
* match response.voci == '#[1]'
* match response.voci[0].indice == 1
* match response.voci[0].stato == 'Non eseguito'

* print '[RecuperoRT-MU] Inizio verifica pagamento (paVerifyPaymentNotice)'
* call read('classpath:utils/psp-paVerifyPaymentNotice.feature')
# * match response == esitoVerifyPayment
* print '[RecuperoRT-MU] Fine verifica pagamento, ccp:', ccp

# Attivo il pagamento

* print '[RecuperoRT-MU] Inizio attivazione pagamento (paGetPayment)'
* def idCart = getCurrentTimeMillis()
* call read('classpath:utils/psp-paGetPayment.feature')
* print '[RecuperoRT-MU] Fine attivazione pagamento'
# * match response.dati == esitoGetPayment

# Verifico la notifica di attivazione

* print '[RecuperoRT-MU] Inizio verifica notifica di attivazione'
* def ccp = numeroAvviso
* call read('classpath:utils/pa-notifica-attivazione.feature')
* print '[RecuperoRT-MU] Fine verifica notifica di attivazione'
# * match response == read('classpath:test/workflow/modellounico/v1/msg/notifica-attivazione.json')

# Il simulatore non manda la ricevuta. Genero FR

* print '[RecuperoRT-MU] Attesa prima di generare le rendicontazioni...'
* call sleep 60000

* print '[RecuperoRT-MU] Inizio generazione rendicontazioni sul simulatore NdP'
* call read('classpath:utils/nodo-genera-rendicontazioni.feature')
* print '[RecuperoRT-MU] Fine generazione rendicontazioni sul simulatore NdP'

* print '[RecuperoRT-MU] Attesa prima di acquisire le rendicontazioni...'
* call sleep 60000

* print '[RecuperoRT-MU] Inizio acquisizione rendicontazioni'
* call read('classpath:utils/govpay-op-acquisisci-rendicontazioni.feature')
* print '[RecuperoRT-MU] Fine acquisizione rendicontazioni'

# Sleep per attendere acquisizione FR

* print '[RecuperoRT-MU] Attesa completamento acquisizione FR...'
* call sleep 60000

# Esecuzione del batch di recupero RT

* print '[RecuperoRT-MU] Inizio batch recupero RT'
* call read('classpath:utils/govpay-op-recupero-rt.feature')
* print '[RecuperoRT-MU] Fine batch recupero RT'

# Sleep per attendere esecuzione batch

* print '[RecuperoRT-MU] Attesa completamento batch recupero RT...'
* call sleep 60000

* def dataRptEnd2 = getDateTime()

* print '[RecuperoRT-MU] Inizio verifica RPP con retry'
* configure retry = { count: 30, interval: 20000 }

Given url backofficeBaseurl
And path '/rpp'
And param esito = 'ESEGUITO'
And param idPendenza = idPendenza
And headers gpAdminBasicAutenticationHeader
And retry until response.numRisultati == 1
When method get
Then status 200
And match response ==
"""
{
	numRisultati: 1, maxRisultati: '##number',
	numPagine: 1,
	risultatiPerPagina: 25,
	pagina: 1,
	prossimiRisultati: '##null',
	risultati: '#[1]'
}
"""
And match response.risultati[0].pendenza.idPendenza == '#(""+idPendenza)'
And match response.risultati[0].rt == '#notnull'
And match response.risultati[0].rpt.versioneOggetto == '#notpresent'
And match response.risultati[0].rt.versioneOggetto == '#notpresent'

* print '[RecuperoRT-MU] Fine verifica RPP'

* def idDominioDet = response.risultati[0].rt.fiscalCode
* def iuvDet = response.risultati[0].rpt.creditorReferenceId
* def ccpDet = response.risultati[0].rt.receiptId

# dettaglio rpp

* print '[RecuperoRT-MU] Inizio verifica dettaglio RPP'

Given url backofficeBaseurl
And path '/rpp', idDominioDet, iuvDet, ccpDet
And headers gpAdminBasicAutenticationHeader
When method get
Then status 200
And match response.pendenza.idPendenza == '#(""+idPendenza)'
And match response.rt == '#notnull'
And match response.rpt.versioneOggetto == '#notpresent'
And match response.rt.versioneOggetto == '#notpresent'

* print '[RecuperoRT-MU] Fine verifica dettaglio RPP'

# gde

* print '[RecuperoRT-MU] Inizio verifica GDE'

Given url backofficeBaseurl
And path '/eventi'
And param idDminio = idDominio
And param iuv = iuv
And param tipoEvento = 'getOrganizationReceiptIuvIur'
And param messaggi = true
And headers gpAdminBasicAutenticationHeader
When method get
Then status 200
And match response == 
"""
{
	numRisultati: '#number', maxRisultati: '##number',
	numPagine: '#number',
	risultatiPerPagina: 25,
	pagina: 1,
	prossimiRisultati: '#ignore',
	risultati: '#array'
}
"""
# idA2A e idPendenza sono valorizzati dal batch RT su tutti gli eventi del
# recupero da ottobre 2026 (govpay-rt-batch, "GDE: valorizzati idPendenza e
# idA2A negli eventi del recupero RT"): prima non lo erano mai, e questo blocco
# li attendeva nulli. Sono cod_applicazione e cod_versamento_ente, quindi qui
# si verificano con i valori veri invece di ignorarli.
And match response.risultati[0] ==
"""
{  
	"id": "#notnull",
	"idDominio":"#(idDominio)",
	"iuv":"#ignore",
	"ccp":"#ignore",
	"idA2A": "#(idA2A)",
	"idPendenza": "#(idPendenza + '')",
	"componente": "API_PAGOPA",
	"categoriaEvento": "INTERFACCIA",
	"ruolo": "CLIENT",
	"tipoEvento": "getOrganizationReceiptIuvIur",
	"sottotipoEvento": "##null",
	"esito": "OK",
	"sottotipoEsito": "##null",
	"dettaglioEsito": "##null",
	"dataEvento": "#notnull",
	"durataEvento": "#notnull",
	"datiPagoPA" : "##null",
	"clusterId" : "#notnull",
	"transactionId" : "#notnull",
	"parametriRichiesta": {
		"dataOraRichiesta":"#regex \\d\\d\\d\\d-\\d\\d-\\d\\dT\\d\\d:\\d\\d:\\d\\d\\.\\d\\d\\d",
		"url": "#notnull",
		"method": "GET",
		"headers": "#array",
		"payload": "##null"
	},
	"parametriRisposta": {
		"dataOraRisposta":"#regex \\d\\d\\d\\d-\\d\\d-\\d\\dT\\d\\d:\\d\\d:\\d\\d\\.\\d\\d\\d",
		"status": 200,
		"headers": "#array",
		"payload": "#notnull"
	}
}
"""
And match response.risultati[0].parametriRichiesta.url == ndpsym_docker_base_url + '/pagopa/rs/bizEvents/organizations/' + idDominio_4 + '/receipts/' + ccpDet + '/paymentoptions/' + iuvDet

