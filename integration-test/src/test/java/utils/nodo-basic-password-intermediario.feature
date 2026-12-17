@ignore
Feature: Password Basic dell'intermediario sul canale Nodo di govpay-pafornode-api

# Dalla 3.11 il simulatore chiama govpay-pafornode-api in HTTP Basic sul canale
# Nodo (/ws), abilitato nel compose della testsuite con
# GOVPAY_PAFORNODE_NODO_BASIC_ENABLED. Username = principal dell'intermediario
# (principalPagoPa), password = hash SHA-512 crypt nella colonna
# intermediari.password. L'API Backoffice v1 del core non gestisce la colonna e
# non la modifica nei PUT successivi: si imposta sul database, una volta creato
# l'intermediario. Valore in chiaro: 'password', come httpPassword della stazione
# nel simulatore.
#
# Parametri: idIntermediario.

Scenario: Impostazione della password

* def DbUtils = Java.type('utils.java.DbUtils')
* def db = new DbUtils(govpayDbConfig)
* def passwordHash = '$6$NdpSymTestBasic$PLqfAYJ4FWLLCv9Mgt/aHDNDSR8qQZZkrULbF9Obk2TClV9gGcKzepmrulqPyEDq0yehBiGsLbc6/YMU754Z//'
* def aggiornati = db.update('UPDATE intermediari SET password = ? WHERE cod_intermediario = ?', passwordHash, idIntermediario)
* match aggiornati == 1
