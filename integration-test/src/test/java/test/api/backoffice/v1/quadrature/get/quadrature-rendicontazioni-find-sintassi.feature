Feature: Validazione sintattica filtri di ricerca

Background:

* callonce read('classpath:utils/common-utils.feature')
* callonce read('classpath:configurazione/v1/anagrafica.feature')
* def backofficeBaseurl = getGovPayApiBaseUrl({api: 'backoffice', versione: 'v1', autenticazione: 'basic'})
* def nomeAPI = '/quadrature/rendicontazioni'

Scenario: Validazione sintattica filtri per data

# No filtri

Given url backofficeBaseurl
And path nomeAPI
And param gruppi = 'FLUSSO_RENDICONTAZIONE'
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

# Filtro flussoRendicontazione.dataFlussoDa formato Date

Given url backofficeBaseurl
And path nomeAPI
And param flussoRendicontazione.dataFlussoDa = '2020-01-01'
And param gruppi = 'FLUSSO_RENDICONTAZIONE'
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

# Filtro flussoRendicontazione.dataFlussoA formato Date

Given url backofficeBaseurl
And path nomeAPI
And param flussoRendicontazione.dataFlussoA = '2020-01-01'
And param gruppi = 'FLUSSO_RENDICONTAZIONE'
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

# Filtro flussoRendicontazione.dataFlussoDa formato DateTime

Given url backofficeBaseurl
And path nomeAPI
And param flussoRendicontazione.dataFlussoDa = '2020-01-01T00:00:00.000'
And param gruppi = 'FLUSSO_RENDICONTAZIONE'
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

# Filtro flussoRendicontazione.dataFlussoA formato DateTime

Given url backofficeBaseurl
And path nomeAPI
And param flussoRendicontazione.dataFlussoA = '2020-01-01T23:59:59.999'
And param gruppi = 'FLUSSO_RENDICONTAZIONE'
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

# Filtro flussoRendicontazione.dataFlussoDa formato DateTime

Given url backofficeBaseurl
And path nomeAPI
And param flussoRendicontazione.dataFlussoDa = '2020-01-01T25:00:00.000'
And param gruppi = 'FLUSSO_RENDICONTAZIONE'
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

# Filtro flussoRendicontazione.dataFlussoA formato DateTime

Given url backofficeBaseurl
And path nomeAPI
And param flussoRendicontazione.dataFlussoA = '2020-01-01T25:59:59.999'
And param gruppi = 'FLUSSO_RENDICONTAZIONE'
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

# Filtro flussoRendicontazione.dataFlussoDa formato non valido

* def dataDaNonValida = '2020-01-01TTT:00:00.000'
* def dataDaParamName = 'flussoRendicontazione.dataFlussoDa'

Given url backofficeBaseurl
And path nomeAPI
And param flussoRendicontazione.dataFlussoDa = dataDaNonValida
And param gruppi = 'FLUSSO_RENDICONTAZIONE'
And headers gpAdminBasicAutenticationHeader
When method get
Then status 400

* match response == { categoria: 'RICHIESTA', codice: 'SINTASSI', descrizione: 'Richiesta non valida', dettaglio: '#notnull' }
* match response.dettaglio contains 'Il formato della data indicata [' + dataDaNonValida + '] per il parametro [' + dataDaParamName + '] non e\' valido.'

# Filtro flussoRendicontazione.dataFlussoA formato DateTime

* def dataANonValida = '2020-01-01TTT:59:59.999'
* def dataAParamName = 'flussoRendicontazione.dataFlussoA'

Given url backofficeBaseurl
And path nomeAPI
And param flussoRendicontazione.dataFlussoA = dataANonValida
And param gruppi = 'FLUSSO_RENDICONTAZIONE'
And headers gpAdminBasicAutenticationHeader
When method get
Then status 400

* match response == { categoria: 'RICHIESTA', codice: 'SINTASSI', descrizione: 'Richiesta non valida', dettaglio: '#notnull' }
* match response.dettaglio contains 'Il formato della data indicata [' + dataANonValida + '] per il parametro [' + dataAParamName + '] non e\' valido.'


# Filtro dataDa formato Date

Given url backofficeBaseurl
And path nomeAPI
And param dataDa = '2020-01-01'
And param gruppi = 'FLUSSO_RENDICONTAZIONE'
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

# Filtro dataA formato Date

Given url backofficeBaseurl
And path nomeAPI
And param dataA = '2020-01-01'
And param gruppi = 'FLUSSO_RENDICONTAZIONE'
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

# Filtro dataDa formato DateTime

Given url backofficeBaseurl
And path nomeAPI
And param dataDa = '2020-01-01T00:00:00.000'
And param gruppi = 'FLUSSO_RENDICONTAZIONE'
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

# Filtro dataA formato DateTime

Given url backofficeBaseurl
And path nomeAPI
And param dataA = '2020-01-01T23:59:59.999'
And param gruppi = 'FLUSSO_RENDICONTAZIONE'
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

# Filtro dataDa formato DateTime

Given url backofficeBaseurl
And path nomeAPI
And param dataDa = '2020-01-01T25:00:00.000'
And param gruppi = 'FLUSSO_RENDICONTAZIONE'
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

# Filtro dataA formato DateTime

Given url backofficeBaseurl
And path nomeAPI
And param dataA = '2020-01-01T25:59:59.999'
And param gruppi = 'FLUSSO_RENDICONTAZIONE'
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

# Filtro dataDa formato non valido

* def dataDaNonValida = '2020-01-01TTT:00:00.000'
* def dataDaParamName = 'dataDa'

Given url backofficeBaseurl
And path nomeAPI
And param dataDa = dataDaNonValida
And param gruppi = 'FLUSSO_RENDICONTAZIONE'
And headers gpAdminBasicAutenticationHeader
When method get
Then status 400

* match response == { categoria: 'RICHIESTA', codice: 'SINTASSI', descrizione: 'Richiesta non valida', dettaglio: '#notnull' }
* match response.dettaglio contains 'Il formato della data indicata [' + dataDaNonValida + '] per il parametro [' + dataDaParamName + '] non e\' valido.'

# Filtro dataA formato DateTime

* def dataANonValida = '2020-01-01TTT:59:59.999'
* def dataAParamName = 'dataA'

Given url backofficeBaseurl
And path nomeAPI
And param dataA = dataANonValida
And param gruppi = 'FLUSSO_RENDICONTAZIONE'
And headers gpAdminBasicAutenticationHeader
When method get
Then status 400

* match response == { categoria: 'RICHIESTA', codice: 'SINTASSI', descrizione: 'Richiesta non valida', dettaglio: '#notnull' }
* match response.dettaglio contains 'Il formato della data indicata [' + dataANonValida + '] per il parametro [' + dataAParamName + '] non e\' valido.'


