@ignore
Feature:

Scenario:
  * def getCurrentTimeMillis =
    """
    function(){ 
	   return java.lang.System.currentTimeMillis() 
    }
    """
    
  * def getBasicAuthenticationHeader =
    """
		function(param) {
		  var temp = param.username + ':' + param.password;
		  var Base64 = Java.type('java.util.Base64');
		  var encoded = Base64.getEncoder().encodeToString(new (Java.type('java.lang.String'))(temp).getBytes());
		  return {'Authorization': 'Basic ' + encoded};
		}
    """
      
  * def getGovPayApiBaseUrl =
    """
		function(param) {
			if(param.api == 'backoffice') {
				// La v2 delle API di backoffice e' servita da console-api, che e' un
				// servizio a se' e non espone il prefisso /rs/<autenticazione>/<versione>.
				// L'autenticazione e' basic, senza sessione: le credenziali vanno su
				// ogni richiesta, e in quel caso il CSRF non e' richiesto.
				if(param.versione == 'v2') {
					return govpay_console_api_url;
				}
				return govpay_api_backoffice_url + '/rs/' + param.autenticazione + '/' + param.versione;
			}

			if(param.api == 'pendenze') {
				// govpay-pendenze-api espone /v2 e /v3, senza il prefisso
				// /rs/<autenticazione>: il metodo di autenticazione lo decide la
				// richiesta, e se non e' previsto il test deve aspettarsi 401 o 403.
				// La v1 non esiste piu': si fallisce subito, per trovare i test
				// rimasti.
				if(param.versione == 'v1') {
					karate.fail('API Pendenze v1 non piu\' disponibile dalla 3.11 (govpay-pendenze-api espone solo v2 e v3)');
				}
				return govpay_api_pendenze_url + '/' + param.versione;
			}
			
			if(param.api == 'ragioneria') {
				return govpay_api_ragioneria_url + '/rs/' + param.autenticazione + '/' + param.versione;
			}
			
			if(param.api == 'pagopa') {
				return govpay_api_pagopa_url;
			}
		
			return '';
			
		}
    """
    
  * def getIuvFromNumeroAvviso =
    """
		function(numeroAvviso) {
				if(numeroAvviso.startsWith("3"))
					return numeroAvviso.substring(1);
				else
					return numeroAvviso.substring(3);
		}
    """

  * def buildNumeroAvviso =
  	"""
  	function(dominio, applicazione) {
  		var NumeroAvvisoBuilder = Java.type('utils.java.NumeroAvvisoBuilder');
  		// GraalJS (Karate 1.x) non converte da solo la stringa del segregationCode ('00') nell'Integer del metodo Java
  		var segregationCode = dominio.segregationCode == null ? null : parseInt(dominio.segregationCode, 10);
  		return NumeroAvvisoBuilder.newNumeroAvviso(dominio.stazione, dominio.auxDigit, segregationCode, applicazione.codificaAvvisi.codificaIuv);
		}
		"""
		
	* def getDate =
		"""
		function(pattern) {
		  var SimpleDateFormat = Java.type('java.text.SimpleDateFormat');
		  var sdf = new SimpleDateFormat('yyyy-MM-dd');
		  var date = new java.util.Date();
		  return sdf.format(date);
		} 
		"""		
		
	* def getDateTime =
		"""
		function(pattern) {
		  var SimpleDateFormat = Java.type('java.text.SimpleDateFormat');
		  var sdf = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS");
		  var date = new java.util.Date();
		  return sdf.format(date);
		} 
		"""	
	
  * def getRandomFiscalNumber =
    """
    function(baseCode){ 
    	// 65B03A112N
    	var anno = Math.floor(Math.random() * (99 - 60 + 1) ) + 60;
    	var giorno = Math.floor(Math.random() * (31 - 1 + 1) ) + 1;
    	var comune = Math.floor(Math.random() * (999 - 100 + 1) ) + 100;
    	return baseCode + anno + 'B'+ giorno +'A' + comune + 'N'; 
    }
    """
    
  * def sleep =
    """
    function(pause){ java.lang.Thread.sleep(pause) }
    """    
    
	* def isImportoConDueDecimali  =
    """
		function(param) {
		  return param.toString().split(".").length == 2 ? param.toString().split(".")[1].length <= 2 : true;  
		}
    """
    
  * def createString = 
	"""
	function(encodedString){ 
		var String = Java.type('java.lang.String');
		return new String(encodedString);
	}
	"""  
    
	* def decodeBase64 = 
	"""
	function(encodedString){ 
		var Base64 = Java.type('java.util.Base64');
		var String = Java.type('java.lang.String');
		return new String(Base64.getDecoder().decode(encodedString));
	}
	"""
	
	* def encodeBase64 = 
	"""
	function(string){ 
		var Base64 = Java.type('java.util.Base64');
		var String = Java.type('java.lang.String');
		return Base64.getEncoder().encodeToString(new String(string).getBytes());
	}
	"""
    
	* def encodeBase64InputStream = 
	"""
	function(inputstream){ 
	  var IOUtils = Java.type('org.apache.commons.io.IOUtils');
		var Base64 = Java.type('java.util.Base64');
		// Karate 1.x: read() di un file con estensione non riconosciuta (.ftl, .payload) restituisce
		// i byte del file, non un InputStream; karate.readAsString restituisce una stringa
		if (karate.typeOf(inputstream) == 'bytes') {
			return Base64.getEncoder().encodeToString(inputstream);
		}
		if (typeof inputstream === 'string') {
			var JString = Java.type('java.lang.String');
			return Base64.getEncoder().encodeToString(new JString(inputstream).getBytes('UTF-8'));
		}
		return Base64.getEncoder().encodeToString(IOUtils.toByteArray(inputstream));
	}
	"""
	
  * def encodeBase64Bytes = 
	"""
	function(bytes){ 
		var Base64 = Java.type('java.util.Base64');
		return Base64.getEncoder().encodeToString(bytes);
	}
	"""
	
  * def replace =
  """
	function(text,placeholder,value) {
	  return text.replace(new RegExp(placeholder, 'g'),value)
	}
  """
  
  * def tail =
  """
	function(string,chars) {
	  var String = Java.type('java.lang.String');
	  var s = new String(string);
	  return s.substring(s.length() - chars, s.length());
	}
  """
  
  * def toUpperCase = 
	"""
	function(string){ 
		var String = Java.type('java.lang.String');
		var s = new String(string);
		return s.toUpperCase();
	}
	"""
	
	* def estraiIdFlussoDallaCausale = 
	"""
	function(string){ 
		var IncassoUtils = Java.type('utils.java.IncassoUtils');
		var String = Java.type('java.lang.String');
		var s = new String(string);
		return IncassoUtils.getRiferimentoIncassoCumulativo(s);
	}
	"""
	
	* def estraiIuvDallaCausale = 
	"""
	function(string){ 
		var IncassoUtils = Java.type('utils.java.IncassoUtils');
		var String = Java.type('java.lang.String');
		var s = new String(string);
		return IncassoUtils.getRiferimentoIncassoSingolo(s);
	}
	"""
	
	* def formattaCausaleRFS = 
	"""
	function(string){ 
		var IncassoUtils = Java.type('utils.java.IncassoUtils');
		var String = Java.type('java.lang.String');
		var s = new String(string);
		return IncassoUtils.formattaCausaleRFS(s);
	}
	"""
	
	* def getDateTimeRispostaMaggioli =
		"""
		function(pattern) {
		  var SimpleDateFormat = Java.type('java.text.SimpleDateFormat');
		  var sdf = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSSZ");
		  var date = new java.util.Date();
		  return sdf.format(date);
		} 
		"""	
	
