Feature: Caricamento pendenza generico

Scenario: Caricamento di una pendenza

# Dalla 3.11 l'API Pendenze v1 non c'e' piu': il caricamento usa la v2, con
# il tipo pendenza predefinito del messaggio (codEntrataSegreteria).

* def idPendenza = getCurrentTimeMillis()
* def pendenzeBasicBaseurl = getGovPayApiBaseUrl({api: 'pendenze', versione: 'v2', autenticazione: 'basic'})
* def pendenzaPut = read('classpath:test/api/pendenza/v2/pendenze/put/msg/pendenza-put_monovoce_riferimento.json')
* set pendenzaPut.idDominio = idDominioPendenza
* set pendenzaPut.soggettoPagatore = soggettoPagatore
* set pendenzaPut.voci[0] = vociPendenza

Given url pendenzeBasicBaseurl
And path 'pendenze', idA2APendenza, idPendenza
And headers autenticationHeader
And request pendenzaPut
When method put
Then status 201

* def numeroAvviso = response.numeroAvviso
* def importo = pendenzaPut.importo


