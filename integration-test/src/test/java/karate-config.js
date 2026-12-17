function() {
	var env = karate.env; // get system property 'karate.env'
	karate.log('karate.env system property was:', env);
	if (!env) {
		env = 'dev';
	}
	if (env == 'dev') {
		// customize
		// e.g. config.foo = 'bar';
	} else if (env == 'e2e') {
		// customize
	}
	karate.configure('connectTimeout', 20000);
	karate.configure('readTimeout', 20000);
	// Karate 1.x: "match each" su una lista vuota fallisce, con Karate 0.9 passava (Issue #928)
	karate.configure('matchEachEmptyAllowed', true);
	var protocol = 'http';
	var servizioNotificaVerificaPort = '8888';
	var govpayUrl = 'http://localhost:8080';

	var config = {
			env: env,
			ndpsym_docker_base_url: 'http://host.docker.internal:8180/govpay-ndpsym',
			govpay_url: 'http://localhost:8080',
			govpay_backoffice_user: 'gpadmin',
			govpay_backoffice_password: 'Password1!',
			ndpsym_url: 'http://localhost:8180/govpay-ndpsym',
			ndpsym_user: 'ndpsym',
			// Utenza HTTP Basic dell'API config del simulatore (/config/rs), richiesta da govpay-ndpsym 2.0 (Issue #906)
			ndpsym_config_user: karate.properties['ndpsym.config.user'] || 'ndpsym',
			ndpsym_config_password: karate.properties['ndpsym.config.password'] || 'ndpsym',
			ente_api_url: 'http://localhost:8888/paServiceImpl',
			// URL del mock dell'ente visto dai container (pafornode-api per la verifica,
			// notify-batch per le ricevute): e' quello del connettore di integrazione delle applicazioni
			ente_api_docker_url: karate.properties['ente.api.docker.url'] || 'http://host.docker.internal:8888/paServiceImpl',
			ente_api_rendicontazioni_url: 'http://localhost:8888/enteRendicontazioni',
			pagopa_api_url: 'http://localhost:8888/pagopa',
			recaptcha_api_url: 'http://localhost:8888/recaptcha',
			appio_api_url: 'http://localhost:8888/appio',
			maggioli_url: 'http://localhost:8888/maggioli',
			govpay_api_backoffice_context : '/govpay-api-backoffice',
			govpay_api_pendenze_context : '/govpay-api-pendenze',
			govpay_api_ragioneria_context : '/govpay-api-ragioneria',
			govpay_api_pagopa_context : '/govpay-api-pagopa',
			govpay_api_jppapdp_context : '/govpay-api-jppapdp',
			govpay_api_backoffice_url : 'http://localhost:8080/govpay-api-backoffice',
			// Dalla 3.11 l'API Pendenze e l'API PagoPA non sono piu' dispiegate su
			// Tomcat: le servono govpay-pendenze-api (/v2 e /v3, nessuna v1) e
			// govpay-pafornode-api (canale del Nodo su /ws/*), container del compose
			// della testsuite (integration-test/docker). Gli URL sono quelli delle
			// porte pubblicate dal compose; si cambiano da riga di comando, es.
			// -Dgovpay.pendenze.api.url=http://host:porta.
			govpay_api_pendenze_url : karate.properties['govpay.pendenze.api.url'] || 'http://localhost:10013',
			govpay_api_ragioneria_url : 'http://localhost:8080/govpay-api-ragioneria',
			govpay_api_pagopa_url : karate.properties['govpay.pafornode.api.url'] || 'http://localhost:10014/ws',
			govpay_api_jppapdp_url : 'http://localhost:8080/govpay-api-jppapdp',
			// console-api espone la v2 delle API di backoffice. Non e' dispiegata
			// nell'application server: e' un servizio a se', con un context radice.
			govpay_console_api_url : 'http://localhost:10008',
			// govpay-notify-batch: spedizione delle notifiche agli applicativi. La
			// testsuite lo avvia con l'operazione spedizioneNotifiche dell'API
			// Backoffice v1, che dalla 3.11 chiama /run di questo URL.
			govpay_notify_batch_url : karate.properties['govpay.notify.batch.url'] || 'http://localhost:10009/api/batch',
			smtpsym_url: 'http://localhost:8025/api',
			govpay_operazioni_baseurl: 'http://localhost:8080/govpay-api-backoffice/rs/basic/v1/operazioni',
			govpayDbConfig: {
				username: karate.properties['govpay.db.username'] || 'govpay',
				password: karate.properties['govpay.db.password'] || 'govpay',
				url: karate.properties['govpay.db.url'] || 'jdbc:postgresql://localhost:5432/govpay',
				driverClassName: karate.properties['govpay.db.driverClassName'] || 'org.postgresql.Driver'
			},
	};

	// Importo base delle spese di notifica SEND configurato nell'istanza sotto test
	// (it.govpay.send.speseNotifica.importoBase, Issue #913): -Dsend.importoBase=2.00; null se non configurato.
	config.sendImportoBase = karate.properties['send.importoBase'] ? Number(karate.properties['send.importoBase']) : null;

	// Header delle chiamate all'API config del simulatore (Issue #906)
	var Base64 = Java.type('java.util.Base64');
	// GraalJS (Karate 1.x): una stringa JavaScript non e' una java.lang.String, quindi .bytes non esiste
	var JString = Java.type('java.lang.String');
	var ndpsymConfigCredenziali = config.ndpsym_config_user + ':' + config.ndpsym_config_password;
	config.ndpsymConfigAutenticationHeader = { 'Authorization': 'Basic ' + Base64.getEncoder().encodeToString(new JString(ndpsymConfigCredenziali).getBytes()) };

	return config;
}
