Feature: Ricerca per filtri sui metadati di paginazione

Background:

* callonce read('classpath:utils/common-utils.feature')
* callonce read('classpath:configurazione/v1/anagrafica.feature')
* callonce read('classpath:configurazione/v1/operazioni-resetCacheConSleep.feature')

* def ragioneriaBaseurl = getGovPayApiBaseUrl({api: 'ragioneria', versione: 'v2', autenticazione: 'basic'})
* def basicAutenticationHeader = getBasicAuthenticationHeader( { username: idA2A, password: pwdA2A } )
* def pathServizio = '/flussiRendicontazione'

* callonce read('classpath:utils/pausa.feature') { millisecondi: 10000 }

Scenario: Ricerca tracciati senza filtri sui metadati di paginazione

Given url ragioneriaBaseurl
And path pathServizio
And headers basicAutenticationHeader
When method get
Then status 200
And match response == 
"""
{
	numRisultati: '#notnull', maxRisultati: '##number',
	numPagine: '#notnull',
	risultatiPerPagina: '#notnull',
	pagina: '#notnull',
	prossimiRisultati: '#notnull',
	risultati: '#[]'
}
"""

Scenario: Ricerca tracciati con metadatiPaginazione true

Given url ragioneriaBaseurl
And path pathServizio
And param metadatiPaginazione = true
And headers basicAutenticationHeader
When method get
Then status 200
And match response == 
"""
{
	numRisultati: '#notnull', maxRisultati: '##number',
	numPagine: '#notnull',
	risultatiPerPagina: '#notnull',
	pagina: '#notnull',
	prossimiRisultati: '#notnull',
	risultati: '#[]'
}
"""

Scenario: Ricerca tracciati con metadatiPaginazione false

Given url ragioneriaBaseurl
And path pathServizio
And param metadatiPaginazione = false
And headers basicAutenticationHeader
When method get
Then status 200
And match response == 
"""
{
	numRisultati: '#notpresent', maxRisultati: '##number',
	numPagine: '#notpresent',
	risultatiPerPagina: '#notnull',
	pagina: '#notnull',
	prossimiRisultati: '#notnull',
	risultati: '#[]'
}
"""

Scenario: Ricerca tracciati con metadatiPaginazione true e risultatiPerPagina = 0

Given url ragioneriaBaseurl
And path pathServizio
And param metadatiPaginazione = true
And param risultatiPerPagina = 0
And headers basicAutenticationHeader
When method get
Then status 200
And match response == 
"""
{
	numRisultati: '#notnull', maxRisultati: '##number',
	numPagine: '#notpresent',
	risultatiPerPagina: 0,
	pagina: '#notnull',
	prossimiRisultati: '#notpresent',
	risultati: '#[0]'
}
"""

Scenario: Ricerca tracciati con maxRisultati true

Given url ragioneriaBaseurl
And path pathServizio
And param maxRisultati = true
And headers basicAutenticationHeader
When method get
Then status 200
And match response == 
"""
{
	numRisultati: '#notnull', maxRisultati: '##number',
	numPagine: '#notnull',
	risultatiPerPagina: '#notnull',
	pagina: '#notnull',
	prossimiRisultati: '#notnull',
	risultati: '#[]'
}
"""

Scenario: Ricerca tracciati con maxRisultati false

Given url ragioneriaBaseurl
And path pathServizio
And param maxRisultati = false
And headers basicAutenticationHeader
When method get
Then status 200
And match response == 
"""
{
	numRisultati: '#notnull', maxRisultati: '##number',
	numPagine: '#notnull',
	risultatiPerPagina: '#notnull',
	pagina: '#notnull',
	prossimiRisultati: '#notnull',
	risultati: '#[]'
}
"""