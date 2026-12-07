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
			ente_api_rendicontazioni_url: 'http://localhost:8888/enteRendicontazioni',
			pagopa_api_url: 'http://localhost:8888/pagopa',
			recaptcha_api_url: 'http://localhost:8888/recaptcha',
			appio_api_url: 'http://localhost:8888/appio',
			maggioli_url: 'http://localhost:8888/maggioli',
			deploy_ear: false,
			govpay_api_backoffice_context : '/govpay-api-backoffice',
			govpay_api_pendenze_context : '/govpay-api-pendenze',
			govpay_api_ragioneria_context : '/govpay-api-ragioneria',
			govpay_api_pagopa_context : '/govpay-api-pagopa',
			govpay_api_jppapdp_context : '/govpay-api-jppapdp',
			govpay_api_backoffice_url : 'http://localhost:8080/govpay-api-backoffice',
			govpay_api_pendenze_url : 'http://localhost:8080/govpay-api-pendenze',
			govpay_api_ragioneria_url : 'http://localhost:8080/govpay-api-ragioneria',
			govpay_api_pagopa_url : 'http://localhost:8080/govpay-api-pagopa',
			govpay_api_jppapdp_url : 'http://localhost:8080/govpay-api-jppapdp',
			// console-api espone la v2 delle API di backoffice. Non e' dispiegata
			// nell'application server: e' un servizio a se', con un context radice.
			govpay_console_api_url : 'http://localhost:10008',
			smtpsym_url: 'http://localhost:8025/api',
			govpay_operazioni_baseurl: 'http://localhost:8080/govpay-api-backoffice/rs/basic/v1/operazioni',
			govpayDbConfig: {
				username: karate.properties['govpay.db.username'] || 'govpay',
				password: karate.properties['govpay.db.password'] || 'govpay',
				url: karate.properties['govpay.db.url'] || 'jdbc:postgresql://localhost:5432/govpay',
				driverClassName: karate.properties['govpay.db.driverClassName'] || 'org.postgresql.Driver'
			},
	};

	if (env == 'wildfly') {
		config.deploy_ear = true;
		config.ndpsym_url = 'http://localhost:8080/govpay-ndpsym';
		config.govpay_api_backoffice_context = '/govpay/backend/api/backoffice';
		config.govpay_api_pendenze_context = '/govpay/backend/api/pendenze';
		config.govpay_api_ragioneria_context = '/govpay/backend/api/ragioneria';
		config.govpay_api_pagopa_context = '/govpay/frontend/api/pagopa';
		config.govpay_api_jppapdp_context = '/govpay/backend/api/jppapdp';
		config.govpay_api_backoffice_url = 'http://localhost:8080/govpay/backend/api/backoffice';
		config.govpay_api_pendenze_url = 'http://localhost:8080/govpay/backend/api/pendenze';
		config.govpay_api_ragioneria_url = 'http://localhost:8080/govpay/backend/api/ragioneria';
		config.govpay_api_pagopa_url = 'http://localhost:8080/govpay/frontend/api/pagopa';
		config.govpay_api_jppapdp_url = 'http://localhost:8080/govpay/backend/api/jppapdp';
		config.govpay_operazioni_baseurl = 'http://localhost:8080/govpay/backend/api/backoffice/rs/basic/v1/operazioni';
		// govpay_console_api_url non cambia: console-api non e' dispiegata
		// nell'application server, gira come servizio a se' anche con wildfly.
	}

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
