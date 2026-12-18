Feature: Ricerca operatori con i parametri di paginazione (console-api v2)

# Corrispettivo v2 di
# test/api/backoffice/v1/operatori/get/operatori-find-byMetadatiPaginazione.feature.
# Vale la stessa nota dei ruoli: l'involucro paginato della v2 non e'
# traducibile campo per campo da quello della v1.

Background:

* callonce read('classpath:utils/common-utils.feature')
* callonce read('classpath:configurazione/v1/anagrafica.feature')
* def basicAutenticationHeader = getBasicAuthenticationHeader( { username: govpay_backoffice_user, password: govpay_backoffice_password } )
* def consoleBaseurl = getGovPayApiBaseUrl({api: 'backoffice', versione: 'v2', autenticazione: 'basic'})
* configure cookies = null

Scenario: Ricerca operatori senza parametri

Given url consoleBaseurl
And path 'operatori'
And headers basicAutenticationHeader
When method get
Then status 200
And match response ==
"""
{
	results: '#[]',
	pagination: { page: '#number', limit: '#number', hasNextPage: '#boolean' }
}
"""

Scenario: Ricerca operatori con total true

Given url consoleBaseurl
And path 'operatori'
And param total = true
And headers basicAutenticationHeader
When method get
Then status 200
And match response.pagination.totalResults == '#number'
And match response.pagination.totalPages == '#number'

Scenario: Ricerca operatori con total false

Given url consoleBaseurl
And path 'operatori'
And param total = false
And headers basicAutenticationHeader
When method get
Then status 200
And match response.pagination.totalResults == '#notpresent'
And match response.pagination.totalPages == '#notpresent'

Scenario: Ricerca operatori con limit

Given url consoleBaseurl
And path 'operatori'
And param limit = 2
And headers basicAutenticationHeader
When method get
Then status 200
And match response.results == '#[_ <= 2]'
And match response.pagination.limit == 2

Scenario: Ricerca operatori con page

Given url consoleBaseurl
And path 'operatori'
And param limit = 1
And param page = 2
And headers basicAutenticationHeader
When method get
Then status 200
And match response.pagination.page == 2

Scenario: Ricerca operatori ordinata

Given url consoleBaseurl
And path 'operatori'
And param sort = 'principal'
And headers basicAutenticationHeader
When method get
Then status 200
And match response.results == '#[_ > 1]'
* def primoAscendente = response.results[0].principal

Given url consoleBaseurl
And path 'operatori'
And param sort = '-principal'
And headers basicAutenticationHeader
When method get
Then status 200
* def primoDiscendente = response.results[0].principal

And match primoAscendente != primoDiscendente

Scenario: Ricerca operatori senza autenticazione

Given url consoleBaseurl
And path 'operatori'
When method get
Then status 401
