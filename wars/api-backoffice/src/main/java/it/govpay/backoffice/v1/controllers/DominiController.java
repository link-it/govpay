/*
 * GovPay - Porta di Accesso al Nodo dei Pagamenti SPC
 * http://www.gov4j.it/govpay
 *
 * Copyright (c) 2014-2026 Link.it srl (http://www.link.it).
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License version 3, as published by
 * the Free Software Foundation.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <http://www.gnu.org/licenses/>.
 *
 */
package it.govpay.backoffice.v1.controllers;

import java.io.ByteArrayOutputStream;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collection;
import java.util.List;
import java.util.Optional;

import org.apache.commons.io.IOUtils;
import org.openspcoop2.generic_project.exception.ServiceException;
import org.openspcoop2.utils.service.context.ContextThreadLocal;
import org.slf4j.Logger;
import org.springframework.security.core.Authentication;

import eu.medsea.mimeutil.MimeUtil;
import it.govpay.backoffice.utils.validazione.semantica.DominioValidator;
import it.govpay.backoffice.v1.beans.ContiAccredito;
import it.govpay.backoffice.v1.beans.ContiAccreditoPost;
import it.govpay.backoffice.v1.beans.DominioPost;
import it.govpay.backoffice.v1.beans.Entrata;
import it.govpay.backoffice.v1.beans.EntrataPost;
import it.govpay.backoffice.v1.beans.ListaContiAccredito;
import it.govpay.backoffice.v1.beans.ListaDomini;
import it.govpay.backoffice.v1.beans.ListaEntrate;
import it.govpay.backoffice.v1.beans.ListaTipiPendenzaDominio;
import it.govpay.backoffice.v1.beans.ListaUnitaOperative;
import it.govpay.backoffice.v1.beans.TipoPendenzaDominio;
import it.govpay.backoffice.v1.beans.TipoPendenzaDominioPost;
import it.govpay.backoffice.v1.beans.UnitaOperativa;
import it.govpay.backoffice.v1.beans.UnitaOperativaPost;
import it.govpay.backoffice.v1.beans.converter.DominiConverter;
import it.govpay.bd.model.IdUnitaOperativa;
import it.govpay.core.autorizzazione.AuthorizationManager;
import it.govpay.core.beans.Costanti;
import it.govpay.core.beans.JSONSerializable;
import it.govpay.core.dao.anagrafica.DominiDAO;
import it.govpay.core.dao.anagrafica.dto.FindDominiDTO;
import it.govpay.core.dao.anagrafica.dto.FindDominiDTOResponse;
import it.govpay.core.dao.anagrafica.dto.FindIbanDTO;
import it.govpay.core.dao.anagrafica.dto.FindIbanDTOResponse;
import it.govpay.core.dao.anagrafica.dto.FindTipiPendenzaDominioDTO;
import it.govpay.core.dao.anagrafica.dto.FindTipiPendenzaDominioDTOResponse;
import it.govpay.core.dao.anagrafica.dto.FindTributiDTO;
import it.govpay.core.dao.anagrafica.dto.FindTributiDTOResponse;
import it.govpay.core.dao.anagrafica.dto.FindUnitaOperativeDTO;
import it.govpay.core.dao.anagrafica.dto.FindUnitaOperativeDTOResponse;
import it.govpay.core.dao.anagrafica.dto.GetDominioDTO;
import it.govpay.core.dao.anagrafica.dto.GetDominioDTOResponse;
import it.govpay.core.dao.anagrafica.dto.GetIbanDTO;
import it.govpay.core.dao.anagrafica.dto.GetIbanDTOResponse;
import it.govpay.core.dao.anagrafica.dto.GetTipoPendenzaDominioDTO;
import it.govpay.core.dao.anagrafica.dto.GetTipoPendenzaDominioDTOResponse;
import it.govpay.core.dao.anagrafica.dto.GetTributoDTO;
import it.govpay.core.dao.anagrafica.dto.GetTributoDTOResponse;
import it.govpay.core.dao.anagrafica.dto.GetUnitaOperativaDTO;
import it.govpay.core.dao.anagrafica.dto.GetUnitaOperativaDTOResponse;
import it.govpay.core.dao.anagrafica.dto.PutDominioDTO;
import it.govpay.core.dao.anagrafica.dto.PutDominioDTOResponse;
import it.govpay.core.dao.anagrafica.dto.PutEntrataDominioDTO;
import it.govpay.core.dao.anagrafica.dto.PutEntrataDominioDTOResponse;
import it.govpay.core.dao.anagrafica.dto.PutIbanAccreditoDTO;
import it.govpay.core.dao.anagrafica.dto.PutIbanAccreditoDTOResponse;
import it.govpay.core.dao.anagrafica.dto.PutTipoPendenzaDominioDTO;
import it.govpay.core.dao.anagrafica.dto.PutTipoPendenzaDominioDTOResponse;
import it.govpay.core.dao.anagrafica.dto.PutUnitaOperativaDTO;
import it.govpay.core.dao.anagrafica.dto.PutUnitaOperativaDTOResponse;
import it.govpay.core.dao.anagrafica.exception.DominioNonTrovatoException;
import it.govpay.core.exceptions.NotAuthorizedException;
import it.govpay.core.exceptions.ValidationException;
import it.govpay.core.utils.GovpayConfig;
import it.govpay.core.utils.UriBuilderUtils;
import it.govpay.core.utils.validator.ValidatorFactory;
import it.govpay.core.utils.validator.ValidatoreIdentificativi;
import it.govpay.core.utils.validator.ValidatoreUtils;
import it.govpay.model.Acl.Diritti;
import it.govpay.model.Acl.Servizio;
import it.govpay.model.Utenza.TIPO_UTENZA;
import jakarta.ws.rs.core.Response;
import jakarta.ws.rs.core.Response.ResponseBuilder;
import jakarta.ws.rs.core.Response.Status;
import jakarta.ws.rs.core.UriInfo;

public class DominiController extends BaseController {

	public DominiController(String nomeServizio,Logger log) {
		super(nomeServizio,log);
	}


	public Response findDomini(Authentication user, UriInfo uriInfo, Integer pagina, Integer risultatiPerPagina, String campi, Boolean abilitato, String ordinamento, String idStazione, Boolean associati, Boolean form, String idDominio, String ragioneSociale, Boolean metadatiPaginazione, Boolean maxRisultati, Boolean intermediato) {
		String methodName = "findDomini";
		String transactionId = ContextThreadLocal.get().getTransactionId();
		this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_IN_CORSO, methodName);
		this.setMaxRisultati(maxRisultati, metadatiPaginazione, true);
		try{
			// autorizzazione sulla API
			try {
				this.isAuthorized(user, Arrays.asList(TIPO_UTENZA.OPERATORE, TIPO_UTENZA.APPLICAZIONE), Arrays.asList(Servizio.ANAGRAFICA_CREDITORE), Arrays.asList(Diritti.LETTURA));
			}catch (NotAuthorizedException e) {
				associati = true;
			}

			if(associati == null)
				associati = true;

			if(Boolean.FALSE.equals(associati)) {
				throw new ValidationException("Il valore indicato per il parametro associati non e' valido.");
			}

			ValidatorFactory vf = ValidatorFactory.newInstance();
			ValidatoreUtils.validaRisultatiPerPagina(vf, Costanti.PARAMETRO_RISULTATI_PER_PAGINA, risultatiPerPagina);

			// Parametri - > DTO Input

			FindDominiDTO listaDominiDTO = new FindDominiDTO(user);

			listaDominiDTO.setLimit(risultatiPerPagina);
			listaDominiDTO.setPagina(pagina);
			listaDominiDTO.setOrderBy(ordinamento);
			listaDominiDTO.setAbilitato(abilitato);
			listaDominiDTO.setCodStazione(idStazione);
			if(Boolean.TRUE.equals(associati)) {
				List<Long> idDominiAutorizzati = AuthorizationManager.getIdDominiAutorizzati(user);
				if(idDominiAutorizzati == null)
					throw AuthorizationManager.toNotAuthorizedExceptionNessunDominioAutorizzato(user);

				listaDominiDTO.setIdDomini(idDominiAutorizzati);
			}
			listaDominiDTO.setFormBackoffice(form);
			listaDominiDTO.setCodDominio(idDominio);
			listaDominiDTO.setRagioneSociale(ragioneSociale);

			listaDominiDTO.setEseguiCount(metadatiPaginazione);
			listaDominiDTO.setEseguiCountConLimit(maxRisultati);
			listaDominiDTO.setIntermediato(intermediato);

			// INIT DAO

			DominiDAO dominiDAO = new DominiDAO();

			// CHIAMATA AL DAO

			FindDominiDTOResponse listaDominiDTOResponse = dominiDAO.findDomini(listaDominiDTO);

			// CONVERT TO JSON DELLA RISPOSTA

			List<it.govpay.backoffice.v1.beans.DominioIndex> results = new ArrayList<>();
			for(it.govpay.bd.model.Dominio dominio: listaDominiDTOResponse.getResults()) {
				results.add(DominiConverter.toRsModelIndex(dominio));
			}

			ListaDomini response = new ListaDomini(results, this.getServicePath(uriInfo),
					listaDominiDTOResponse.getTotalResults(), pagina, risultatiPerPagina, this.maxRisultatiBigDecimal);

			this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_COMPLETATA, methodName);
			return this.handleResponseOk(Response.status(Status.OK).entity(response.toJSON(campi)),transactionId).build();

		}catch (Exception e) {
			return this.handleException(methodName, e, transactionId);
		} finally {
			this.logContext(ContextThreadLocal.get());
		}

	}



	public Response findContiAccredito(Authentication user, UriInfo uriInfo, String idDominio, Integer pagina, Integer risultatiPerPagina, String ordinamento, String campi, Boolean abilitato, String iban, Boolean metadatiPaginazione, Boolean maxRisultati) {
		String methodName = "findContiAccredito";
		String transactionId = ContextThreadLocal.get().getTransactionId();
		this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_IN_CORSO, methodName);
		this.setMaxRisultati(maxRisultati, metadatiPaginazione, true);
		try{
			// autorizzazione sulla API
			this.isAuthorized(user, Arrays.asList(TIPO_UTENZA.OPERATORE, TIPO_UTENZA.APPLICAZIONE), Arrays.asList(Servizio.ANAGRAFICA_CREDITORE), Arrays.asList(Diritti.LETTURA));

			ValidatoreIdentificativi validatoreId = ValidatoreIdentificativi.newInstance();
			validatoreId.validaIdDominio(Costanti.PARAM_ID_DOMINIO, idDominio);

			ValidatorFactory vf = ValidatorFactory.newInstance();
			ValidatoreUtils.validaRisultatiPerPagina(vf, Costanti.PARAMETRO_RISULTATI_PER_PAGINA, risultatiPerPagina);

			List<String> dominiAutorizzati = AuthorizationManager.getDominiAutorizzati(user);
			if(dominiAutorizzati == null)
				throw AuthorizationManager.toNotAuthorizedExceptionNessunDominioAutorizzato(user);

			if(!dominiAutorizzati.isEmpty()) {
				if(!dominiAutorizzati.contains(idDominio)) {
					throw AuthorizationManager.toNotAuthorizedException(user, Costanti.MSG_L_ENTE_CREDITORE_NON_E_TRA_QUELLI_ASSOCIATI_ALL_UTENZA);
				}
			}

			// Parametri - > DTO Input

			FindIbanDTO listaDominiIbanDTO = new FindIbanDTO(user, idDominio);

			listaDominiIbanDTO.setLimit(risultatiPerPagina);
			listaDominiIbanDTO.setPagina(pagina);
			listaDominiIbanDTO.setOrderBy(ordinamento);
			listaDominiIbanDTO.setAbilitato(abilitato);
			listaDominiIbanDTO.setIban(iban);

			listaDominiIbanDTO.setEseguiCount(metadatiPaginazione);
			listaDominiIbanDTO.setEseguiCountConLimit(maxRisultati);

			// INIT DAO

			DominiDAO dominiDAO = new DominiDAO();

			// CHIAMATA AL DAO

			FindIbanDTOResponse listaDominiIbanDTOResponse = dominiDAO.findIban(listaDominiIbanDTO);

			// CONVERT TO JSON DELLA RISPOSTA

			List<it.govpay.backoffice.v1.beans.ContiAccredito> results = new ArrayList<>();
			for(it.govpay.bd.model.IbanAccredito ibanAccredito: listaDominiIbanDTOResponse.getResults()) {
				results.add(DominiConverter.toIbanRsModel(ibanAccredito));
			}

			ListaContiAccredito response = new ListaContiAccredito(results, this.getServicePath(uriInfo),
					listaDominiIbanDTOResponse.getTotalResults(), pagina, risultatiPerPagina, this.maxRisultatiBigDecimal);

			this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_COMPLETATA, methodName);
			return this.handleResponseOk(Response.status(Status.OK).entity(response.toJSON(campi)),transactionId).build();

		}catch (Exception e) {
			return this.handleException(methodName, e, transactionId);
		} finally {
			this.logContext(ContextThreadLocal.get());
		}
	}

	public Response getContiAccredito(Authentication user, String idDominio, String ibanAccredito) {
		String methodName = "getContiAccredito";
		String transactionId = ContextThreadLocal.get().getTransactionId();
		this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_IN_CORSO, methodName);
		try{
			// autorizzazione sulla API
			this.isAuthorized(user, Arrays.asList(TIPO_UTENZA.OPERATORE, TIPO_UTENZA.APPLICAZIONE), Arrays.asList(Servizio.ANAGRAFICA_CREDITORE), Arrays.asList(Diritti.LETTURA));

			ValidatoreIdentificativi validatoreId = ValidatoreIdentificativi.newInstance();
			validatoreId.validaIdDominio(Costanti.PARAM_ID_DOMINIO, idDominio);
			validatoreId.validaIdIbanAccredito(Costanti.PARAM_IBAN_ACCREDITO, ibanAccredito);

			List<String> dominiAutorizzati = AuthorizationManager.getDominiAutorizzati(user);
			if(dominiAutorizzati == null)
				throw AuthorizationManager.toNotAuthorizedExceptionNessunDominioAutorizzato(user);

			if(!dominiAutorizzati.isEmpty()) {
				if(!dominiAutorizzati.contains(idDominio)) {
					throw AuthorizationManager.toNotAuthorizedException(user, Costanti.MSG_L_ENTE_CREDITORE_NON_E_TRA_QUELLI_ASSOCIATI_ALL_UTENZA);
				}
			}

			// Parametri - > DTO Input

			GetIbanDTO getIbanDTO = new GetIbanDTO(user, idDominio, ibanAccredito);

			// INIT DAO

			DominiDAO dominiDAO = new DominiDAO();

			// CHIAMATA AL DAO

			GetIbanDTOResponse getDominiIbanDTOResponse = dominiDAO.getIban(getIbanDTO);

			// CONVERT TO JSON DELLA RISPOSTA

			ContiAccredito response = DominiConverter.toIbanRsModel(getDominiIbanDTOResponse.getIbanAccredito());

			this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_COMPLETATA, methodName);
			return this.handleResponseOk(Response.status(Status.OK).entity(response.toJSON(null)),transactionId).build();

		}catch (Exception e) {
			return this.handleException(methodName, e, transactionId);
		} finally {
			this.logContext(ContextThreadLocal.get());
		}
	}

	public Response addContiAccredito(Authentication user, String idDominio, String ibanAccredito, java.io.InputStream is) {
		String methodName = "addContiAccredito";
		String transactionId = ContextThreadLocal.get().getTransactionId();
		this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_IN_CORSO, methodName);
		try(ByteArrayOutputStream baos= new ByteArrayOutputStream();){
			// salvo il json ricevuto
			IOUtils.copy(is, baos);
			// autorizzazione sulla API
			this.isAuthorized(user, Arrays.asList(TIPO_UTENZA.OPERATORE, TIPO_UTENZA.APPLICAZIONE), Arrays.asList(Servizio.ANAGRAFICA_CREDITORE), Arrays.asList(Diritti.SCRITTURA));

			String jsonRequest = baos.toString();
			ContiAccreditoPost ibanAccreditoRequest= JSONSerializable.parse(jsonRequest, ContiAccreditoPost.class);

			ValidatoreIdentificativi validatoreId = ValidatoreIdentificativi.newInstance();
			validatoreId.validaIdDominio(Costanti.PARAM_ID_DOMINIO, idDominio);
			validatoreId.validaIdIbanAccredito(Costanti.PARAM_IBAN_ACCREDITO, ibanAccredito);

			ibanAccreditoRequest.validate();

			List<String> dominiAutorizzati = AuthorizationManager.getDominiAutorizzati(user);
			if(dominiAutorizzati == null)
				throw AuthorizationManager.toNotAuthorizedExceptionNessunDominioAutorizzato(user);

			if(!dominiAutorizzati.isEmpty()) {
				if(!dominiAutorizzati.contains(idDominio)) {
					throw AuthorizationManager.toNotAuthorizedException(user, Costanti.MSG_L_ENTE_CREDITORE_NON_E_TRA_QUELLI_ASSOCIATI_ALL_UTENZA);
				}
			}

			PutIbanAccreditoDTO putibanAccreditoDTO = DominiConverter.getPutIbanAccreditoDTO(ibanAccreditoRequest, idDominio, ibanAccredito, user);

			DominiDAO dominiDAO = new DominiDAO(false);

			PutIbanAccreditoDTOResponse putIbanAccreditoDTOResponse = dominiDAO.createOrUpdateIbanAccredito(putibanAccreditoDTO);

			Status responseStatus = putIbanAccreditoDTOResponse.isCreated() ?  Status.CREATED : Status.OK;

			this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_COMPLETATA, methodName);
			return this.handleResponseOk(Response.status(responseStatus),transactionId).build();
		}catch (Exception e) {
			return this.handleException(methodName, e, transactionId);
		} finally {
			this.logContext(ContextThreadLocal.get());
		}
	}

	public Response findEntrate(Authentication user, UriInfo uriInfo, String idDominio, Integer pagina, Integer risultatiPerPagina, String ordinamento, String campi, Boolean abilitato, String descrizione, Boolean metadatiPaginazione, Boolean maxRisultati) {
		String methodName = "findEntrate";
		String transactionId = ContextThreadLocal.get().getTransactionId();
		this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_IN_CORSO, methodName);
		this.setMaxRisultati(maxRisultati, metadatiPaginazione, true);
		try{
			// autorizzazione sulla API
			this.isAuthorized(user, Arrays.asList(TIPO_UTENZA.OPERATORE, TIPO_UTENZA.APPLICAZIONE), Arrays.asList(Servizio.ANAGRAFICA_CREDITORE), Arrays.asList(Diritti.LETTURA));

			ValidatoreIdentificativi validatoreId = ValidatoreIdentificativi.newInstance();
			validatoreId.validaIdDominio(Costanti.PARAM_ID_DOMINIO, idDominio);

			ValidatorFactory vf = ValidatorFactory.newInstance();
			ValidatoreUtils.validaRisultatiPerPagina(vf, Costanti.PARAMETRO_RISULTATI_PER_PAGINA, risultatiPerPagina);

			List<String> dominiAutorizzati = AuthorizationManager.getDominiAutorizzati(user);
			if(dominiAutorizzati == null)
				throw AuthorizationManager.toNotAuthorizedExceptionNessunDominioAutorizzato(user);

			if(!dominiAutorizzati.isEmpty()) {
				if(!dominiAutorizzati.contains(idDominio)) {
					throw AuthorizationManager.toNotAuthorizedException(user, Costanti.MSG_L_ENTE_CREDITORE_NON_E_TRA_QUELLI_ASSOCIATI_ALL_UTENZA);
				}
			}

			// Parametri - > DTO Input

			FindTributiDTO listaDominiEntrateDTO = new FindTributiDTO(user, idDominio);

			listaDominiEntrateDTO.setLimit(risultatiPerPagina);
			listaDominiEntrateDTO.setPagina(pagina);
			listaDominiEntrateDTO.setOrderBy(ordinamento);
			listaDominiEntrateDTO.setAbilitato(abilitato);
			listaDominiEntrateDTO.setDescrizione(descrizione);

			listaDominiEntrateDTO.setEseguiCount(metadatiPaginazione);
			listaDominiEntrateDTO.setEseguiCountConLimit(maxRisultati);

			// INIT DAO

			DominiDAO dominiDAO = new DominiDAO();

			// CHIAMATA AL DAO

			FindTributiDTOResponse listaDominiEntrateDTOResponse = dominiDAO.findTributi(listaDominiEntrateDTO);

			// CONVERT TO JSON DELLA RISPOSTA

			List<it.govpay.backoffice.v1.beans.Entrata> results = new ArrayList<>();
			for(GetTributoDTOResponse tributo: listaDominiEntrateDTOResponse.getResults()) {
				results.add(DominiConverter.toEntrataRsModel(tributo));
			}

			ListaEntrate response = new ListaEntrate(results, this.getServicePath(uriInfo),
					listaDominiEntrateDTOResponse.getTotalResults(), pagina, risultatiPerPagina, this.maxRisultatiBigDecimal);

			this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_COMPLETATA, methodName);
			return this.handleResponseOk(Response.status(Status.OK).entity(response.toJSON(campi)),transactionId).build();

		}catch (Exception e) {
			return this.handleException(methodName, e, transactionId);
		} finally {
			this.logContext(ContextThreadLocal.get());
		}
	}

	public Response getEntrata(Authentication user, String idDominio, String idEntrata) {
		String methodName = "getEntrata";
		String transactionId = ContextThreadLocal.get().getTransactionId();
		this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_IN_CORSO, methodName);
		try{
			// autorizzazione sulla API
			this.isAuthorized(user, Arrays.asList(TIPO_UTENZA.OPERATORE, TIPO_UTENZA.APPLICAZIONE), Arrays.asList(Servizio.ANAGRAFICA_CREDITORE), Arrays.asList(Diritti.LETTURA));

			ValidatoreIdentificativi validatoreId = ValidatoreIdentificativi.newInstance();
			validatoreId.validaIdDominio(Costanti.PARAM_ID_DOMINIO, idDominio);
			validatoreId.validaIdEntrata(Costanti.PARAM_ID_ENTRATA, idEntrata);

			List<String> dominiAutorizzati = AuthorizationManager.getDominiAutorizzati(user);
			if(dominiAutorizzati == null)
				throw AuthorizationManager.toNotAuthorizedExceptionNessunDominioAutorizzato(user);

			if(!dominiAutorizzati.isEmpty()) {
				if(!dominiAutorizzati.contains(idDominio)) {
					throw AuthorizationManager.toNotAuthorizedException(user, Costanti.MSG_L_ENTE_CREDITORE_NON_E_TRA_QUELLI_ASSOCIATI_ALL_UTENZA);
				}
			}

			// Parametri - > DTO Input

			GetTributoDTO getDominioEntrataDTO = new GetTributoDTO(user, idDominio, idEntrata);

			// INIT DAO

			DominiDAO dominiDAO = new DominiDAO();

			// CHIAMATA AL DAO

			GetTributoDTOResponse listaDominiEntrateDTOResponse = dominiDAO.getTributo(getDominioEntrataDTO);

			// CONVERT TO JSON DELLA RISPOSTA

			Entrata response = DominiConverter.toEntrataRsModel(listaDominiEntrateDTOResponse);

			this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_COMPLETATA, methodName);
			return this.handleResponseOk(Response.status(Status.OK).entity(response.toJSON(null)),transactionId).build();

		}catch (Exception e) {
			return this.handleException(methodName, e, transactionId);
		} finally {
			this.logContext(ContextThreadLocal.get());
		}
	}

	public Response addEntrata(Authentication user, String idDominio, String idEntrata, java.io.InputStream is) {
		String methodName = "addEntrata";
		String transactionId = ContextThreadLocal.get().getTransactionId();
		this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_IN_CORSO, methodName);
		try(ByteArrayOutputStream baos= new ByteArrayOutputStream();){
			// salvo il json ricevuto
			IOUtils.copy(is, baos);

			// autorizzazione sulla API
			this.isAuthorized(user, Arrays.asList(TIPO_UTENZA.OPERATORE, TIPO_UTENZA.APPLICAZIONE), Arrays.asList(Servizio.ANAGRAFICA_CREDITORE), Arrays.asList(Diritti.SCRITTURA));

			String jsonRequest = baos.toString();
			EntrataPost entrataRequest= JSONSerializable.parse(jsonRequest, EntrataPost.class);

			ValidatoreIdentificativi validatoreId = ValidatoreIdentificativi.newInstance();
			validatoreId.validaIdDominio(Costanti.PARAM_ID_DOMINIO, idDominio);
			validatoreId.validaIdEntrata(Costanti.PARAM_ID_ENTRATA, idEntrata);

			entrataRequest.validate();

			List<String> dominiAutorizzati = AuthorizationManager.getDominiAutorizzati(user);
			if(dominiAutorizzati == null)
				throw AuthorizationManager.toNotAuthorizedExceptionNessunDominioAutorizzato(user);

			if(!dominiAutorizzati.isEmpty()) {
				if(!dominiAutorizzati.contains(idDominio)) {
					throw AuthorizationManager.toNotAuthorizedException(user, Costanti.MSG_L_ENTE_CREDITORE_NON_E_TRA_QUELLI_ASSOCIATI_ALL_UTENZA);
				}
			}

			PutEntrataDominioDTO putEntrataDTO = DominiConverter.getPutEntrataDominioDTO(entrataRequest, idDominio, idEntrata, user);

			DominiDAO dominiDAO = new DominiDAO(false);
			PutEntrataDominioDTOResponse putEntrataDTOResponse = dominiDAO.createOrUpdateEntrataDominio(putEntrataDTO);

			Status responseStatus = putEntrataDTOResponse.isCreated() ?  Status.CREATED : Status.OK;

			this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_COMPLETATA, methodName);
			return this.handleResponseOk(Response.status(responseStatus),transactionId).build();
		}catch (Exception e) {
			return this.handleException(methodName, e, transactionId);
		} finally {
			this.logContext(ContextThreadLocal.get());
		}
	}

	public Response getDominio(Authentication user, String idDominio) {
		String methodName = "getDominio";
		String transactionId = ContextThreadLocal.get().getTransactionId();
		this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_IN_CORSO, methodName);
		try{
			// autorizzazione sulla API
			this.isAuthorized(user, Arrays.asList(TIPO_UTENZA.OPERATORE, TIPO_UTENZA.APPLICAZIONE), Arrays.asList(Servizio.ANAGRAFICA_CREDITORE), Arrays.asList(Diritti.LETTURA));

			ValidatoreIdentificativi validatoreId = ValidatoreIdentificativi.newInstance();
			validatoreId.validaIdDominio(Costanti.PARAM_ID_DOMINIO, idDominio);

			// Parametri - > DTO Input

			GetDominioDTO getDominioDTO = new GetDominioDTO(user, idDominio);

			List<String> dominiAutorizzati = AuthorizationManager.getDominiAutorizzati(user);
			if(dominiAutorizzati == null)
				throw AuthorizationManager.toNotAuthorizedExceptionNessunDominioAutorizzato(user);

			if(!dominiAutorizzati.isEmpty()) {
				if(!dominiAutorizzati.contains(idDominio)) {
					throw AuthorizationManager.toNotAuthorizedException(user, Costanti.MSG_L_ENTE_CREDITORE_NON_E_TRA_QUELLI_ASSOCIATI_ALL_UTENZA);
				}
			}

			// INIT DAO

			DominiDAO dominiDAO = new DominiDAO();

			// CHIAMATA AL DAO

			GetDominioDTOResponse listaDominiDTOResponse = dominiDAO.getDominio(getDominioDTO);

			// CONVERT TO JSON DELLA RISPOSTA

			it.govpay.backoffice.v1.beans.Dominio response = DominiConverter.toRsModel(listaDominiDTOResponse.getDominio(), listaDominiDTOResponse.getUo(), listaDominiDTOResponse.getTributi(), listaDominiDTOResponse.getIban(), listaDominiDTOResponse.getTipiVersamentoDominio());

			this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_COMPLETATA, methodName);
			return this.handleResponseOk(Response.status(Status.OK).entity(response.toJSON(null)),transactionId).build();

		}catch (Exception e) {
			return this.handleException(methodName, e, transactionId);
		} finally {
			this.logContext(ContextThreadLocal.get());
		}
	}

	public Response addDominio(Authentication user, String idDominio, java.io.InputStream is) {
		String methodName = "addDominio";
		String transactionId = ContextThreadLocal.get().getTransactionId();
		this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_IN_CORSO, methodName);
		try(ByteArrayOutputStream baos= new ByteArrayOutputStream();){
			// salvo il json ricevuto
			IOUtils.copy(is, baos);

			// autorizzazione sulla API
			this.isAuthorized(user, Arrays.asList(TIPO_UTENZA.OPERATORE, TIPO_UTENZA.APPLICAZIONE), Arrays.asList(Servizio.ANAGRAFICA_CREDITORE), Arrays.asList(Diritti.SCRITTURA));

			String jsonRequest = baos.toString();
			DominioPost dominioRequest= JSONSerializable.parse(jsonRequest, DominioPost.class);

			ValidatoreIdentificativi validatoreId = ValidatoreIdentificativi.newInstance();
			validatoreId.validaIdDominio(Costanti.PARAM_ID_DOMINIO, idDominio);

			dominioRequest.validate();

			PutDominioDTO putDominioDTO = DominiConverter.getPutDominioDTO(dominioRequest, idDominio, user);

			putDominioDTO.setIdDomini(AuthorizationManager.getIdDominiAutorizzati(user));
			putDominioDTO.setCodDomini(AuthorizationManager.getDominiAutorizzati(user));

			DominiDAO dominiDAO = new DominiDAO(false);

			byte[] logoAttuale = leggiLogoAttuale(dominiDAO, user, idDominio).orElse(null);

			// la GET restituisce il logo come link: se la richiesta lo ripropone il logo resta quello salvato
			if(UriBuilderUtils.getLogoDominio(idDominio).equals(dominioRequest.getLogo())) {
				putDominioDTO.getDominio().setLogo(logoAttuale);
			}

			new DominioValidator(putDominioDTO.getDominio(), logoAttuale).validazioneSemantica();

			PutDominioDTOResponse putDominioDTOResponse = dominiDAO.createOrUpdate(putDominioDTO);

			Status responseStatus = putDominioDTOResponse.isCreated() ?  Status.CREATED : Status.OK;

			this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_COMPLETATA, methodName);
			return this.handleResponseOk(Response.status(responseStatus),transactionId).build();
		}catch (Exception e) {
			return this.handleException(methodName, e, transactionId);
		} finally {
			this.logContext(ContextThreadLocal.get());
		}
	}

	private static Optional<byte[]> leggiLogoAttuale(DominiDAO dominiDAO, Authentication user, String idDominio) throws ServiceException {
		try {
			return Optional.ofNullable(dominiDAO.getLogo(new GetDominioDTO(user, idDominio)));
		} catch (DominioNonTrovatoException e) {
			// dominio nuovo o senza logo
			return Optional.empty();
		}
	}

	public Response findTipiPendenza(Authentication user, UriInfo uriInfo, String idDominio, Integer pagina, Integer risultatiPerPagina, String ordinamento, String campi, Boolean abilitato, String tipo, Boolean associati, Boolean form, Boolean trasformazione, String descrizione, Boolean metadatiPaginazione, Boolean maxRisultati) {
		String methodName = "findTipiPendenza";
		String transactionId = ContextThreadLocal.get().getTransactionId();
		this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_IN_CORSO, methodName);
		this.setMaxRisultati(maxRisultati, metadatiPaginazione, true);
		try{
			try {
				// autorizzazione sulla API
				this.isAuthorized(user, Arrays.asList(TIPO_UTENZA.OPERATORE, TIPO_UTENZA.APPLICAZIONE), Arrays.asList(Servizio.ANAGRAFICA_CREDITORE), Arrays.asList(Diritti.LETTURA));
			}catch (NotAuthorizedException e) {
				associati = true;
			}

			ValidatoreIdentificativi validatoreId = ValidatoreIdentificativi.newInstance();
			validatoreId.validaIdDominio(Costanti.PARAM_ID_DOMINIO, idDominio);

			ValidatorFactory vf = ValidatorFactory.newInstance();
			ValidatoreUtils.validaRisultatiPerPagina(vf, Costanti.PARAMETRO_RISULTATI_PER_PAGINA, risultatiPerPagina);

			if(associati != null && associati) {
				List<String> codDominiAutorizzati = AuthorizationManager.getDominiAutorizzati(user);
				if(codDominiAutorizzati == null)
					throw AuthorizationManager.toNotAuthorizedExceptionNessunDominioAutorizzato(user);
				if(!codDominiAutorizzati.isEmpty() && !codDominiAutorizzati.contains(idDominio)) {
					throw AuthorizationManager.toNotAuthorizedException(user, idDominio, null);
				}
			}

			// Parametri - > DTO Input

			FindTipiPendenzaDominioDTO findTipiPendenzaDominioDTO = new FindTipiPendenzaDominioDTO(user);

			findTipiPendenzaDominioDTO.setLimit(risultatiPerPagina);
			findTipiPendenzaDominioDTO.setPagina(pagina);
			findTipiPendenzaDominioDTO.setOrderBy(ordinamento);
			findTipiPendenzaDominioDTO.setCodDominio(idDominio);
			findTipiPendenzaDominioDTO.setAbilitato(abilitato);
			findTipiPendenzaDominioDTO.setFormBackoffice(form);
			findTipiPendenzaDominioDTO.setTrasformazione(trasformazione);
			findTipiPendenzaDominioDTO.setDescrizione(descrizione);

			findTipiPendenzaDominioDTO.setEseguiCount(metadatiPaginazione);
			findTipiPendenzaDominioDTO.setEseguiCountConLimit(maxRisultati);

			if(associati != null) {
				if(associati.booleanValue()) {
					List<Long> idTipiVersamentoAutorizzati = AuthorizationManager.getIdTipiVersamentoAutorizzati(user);
					if(idTipiVersamentoAutorizzati == null)
						throw AuthorizationManager.toNotAuthorizedExceptionNessunTipoVersamentoAutorizzato(user);

					findTipiPendenzaDominioDTO.setIdTipiVersamento(idTipiVersamentoAutorizzati);
				} else {
					// donothing
				}
			}
			// INIT DAO

			DominiDAO dominiDAO = new DominiDAO();

			// CHIAMATA AL DAO

			FindTipiPendenzaDominioDTOResponse findTipiPendenzaDominioDTOResponse = dominiDAO.findTipiPendenza(findTipiPendenzaDominioDTO);

			// CONVERT TO JSON DELLA RISPOSTA

			List<it.govpay.backoffice.v1.beans.TipoPendenzaDominio> results = new ArrayList<>();
			for(GetTipoPendenzaDominioDTOResponse tipoVersamentoDominio: findTipiPendenzaDominioDTOResponse.getResults()) {
				results.add(DominiConverter.toTipoPendenzaRsModel(tipoVersamentoDominio));
			}

			ListaTipiPendenzaDominio response = new ListaTipiPendenzaDominio(results, this.getServicePath(uriInfo),
					findTipiPendenzaDominioDTOResponse.getTotalResults(), pagina, risultatiPerPagina, this.maxRisultatiBigDecimal);

			this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_COMPLETATA, methodName);
			return this.handleResponseOk(Response.status(Status.OK).entity(response.toJSON(campi)),transactionId).build();

		}catch (Exception e) {
			return this.handleException(methodName, e, transactionId);
		} finally {
			this.logContext(ContextThreadLocal.get());
		}
	}

	public Response getTipoPendenza(Authentication user, String idDominio, String idTipoPendenza) {
		String methodName = "getTipoPendenza";
		String transactionId = ContextThreadLocal.get().getTransactionId();
		this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_IN_CORSO, methodName);
		try{
			// autorizzazione sulla API
			this.isAuthorized(user, Arrays.asList(TIPO_UTENZA.OPERATORE, TIPO_UTENZA.APPLICAZIONE), Arrays.asList(Servizio.ANAGRAFICA_CREDITORE), Arrays.asList(Diritti.LETTURA));

			ValidatoreIdentificativi validatoreId = ValidatoreIdentificativi.newInstance();
			validatoreId.validaIdDominio(Costanti.PARAM_ID_DOMINIO, idDominio);
			validatoreId.validaIdTipoVersamento(Costanti.PARAM_ID_TIPO_PENDENZA, idTipoPendenza);

			List<String> dominiAutorizzati = AuthorizationManager.getDominiAutorizzati(user);
			if(dominiAutorizzati == null)
				throw AuthorizationManager.toNotAuthorizedExceptionNessunDominioAutorizzato(user);

			if(!dominiAutorizzati.isEmpty()) {
				if(!dominiAutorizzati.contains(idDominio)) {
					throw AuthorizationManager.toNotAuthorizedException(user, Costanti.MSG_L_ENTE_CREDITORE_NON_E_TRA_QUELLI_ASSOCIATI_ALL_UTENZA);
				}
			}

			// Parametri - > DTO Input

			GetTipoPendenzaDominioDTO getTipoPendenzaDominioDTO = new GetTipoPendenzaDominioDTO(user, idDominio, idTipoPendenza);


			List<String> tipiVersamentoAutorizzati = AuthorizationManager.getTipiVersamentoAutorizzati(user);
			if(tipiVersamentoAutorizzati == null)
				throw AuthorizationManager.toNotAuthorizedExceptionNessunTipoVersamentoAutorizzato(user);

			if(!tipiVersamentoAutorizzati.isEmpty()) {
				if(!tipiVersamentoAutorizzati.contains(idTipoPendenza)) {
					throw AuthorizationManager.toNotAuthorizedException(user, "il tipo pendenza non e' tra quelli associati all'utenza");
				}
			}

			// INIT DAO

			DominiDAO dominiDAO = new DominiDAO();

			// CHIAMATA AL DAO

			GetTipoPendenzaDominioDTOResponse getTipoPendenzaDominioDTOResponse = dominiDAO.getTipoPendenza(getTipoPendenzaDominioDTO);

			// CONVERT TO JSON DELLA RISPOSTA

			TipoPendenzaDominio response = DominiConverter.toTipoPendenzaRsModel(getTipoPendenzaDominioDTOResponse);

			this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_COMPLETATA, methodName);
			return this.handleResponseOk(Response.status(Status.OK).entity(response.toJSON(null)),transactionId).build();

		}catch (Exception e) {
			return this.handleException(methodName, e, transactionId);
		} finally {
			this.logContext(ContextThreadLocal.get());
		}
	}

	public Response addTipoPendenza(Authentication user, String idDominio, String idTipoPendenza, java.io.InputStream is) {
		String methodName = "addTipoPendenza";
		String transactionId = ContextThreadLocal.get().getTransactionId();
		this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_IN_CORSO, methodName);
		try(ByteArrayOutputStream baos= new ByteArrayOutputStream();){
			// salvo il json ricevuto
			IOUtils.copy(is, baos);

			// autorizzazione sulla API
			this.isAuthorized(user, Arrays.asList(TIPO_UTENZA.OPERATORE, TIPO_UTENZA.APPLICAZIONE), Arrays.asList(Servizio.ANAGRAFICA_CREDITORE), Arrays.asList(Diritti.SCRITTURA));

			String jsonRequest = baos.toString();
			TipoPendenzaDominioPost tipoPendenzaRequest= JSONSerializable.parse(jsonRequest, TipoPendenzaDominioPost.class);

			ValidatoreIdentificativi validatoreId = ValidatoreIdentificativi.newInstance();
			validatoreId.validaIdDominio(Costanti.PARAM_ID_DOMINIO, idDominio);
			validatoreId.validaIdTipoVersamento(Costanti.PARAM_ID_TIPO_PENDENZA, idTipoPendenza);

			tipoPendenzaRequest.validate();

			List<String> dominiAutorizzati = AuthorizationManager.getDominiAutorizzati(user);
			if(dominiAutorizzati == null)
				throw AuthorizationManager.toNotAuthorizedExceptionNessunDominioAutorizzato(user);

			if(!dominiAutorizzati.isEmpty()) {
				if(!dominiAutorizzati.contains(idDominio)) {
					throw AuthorizationManager.toNotAuthorizedException(user, Costanti.MSG_L_ENTE_CREDITORE_NON_E_TRA_QUELLI_ASSOCIATI_ALL_UTENZA);
				}
			}

			List<String> tipiVersamentoAutorizzati = AuthorizationManager.getTipiVersamentoAutorizzati(user);
			if(tipiVersamentoAutorizzati == null)
				throw AuthorizationManager.toNotAuthorizedExceptionNessunTipoVersamentoAutorizzato(user);

			if(!tipiVersamentoAutorizzati.isEmpty()) {
				if(!tipiVersamentoAutorizzati.contains(idTipoPendenza)) {
					throw AuthorizationManager.toNotAuthorizedException(user, "il tipo pendenza non e' tra quelli associati all'utenza");
				}
			}

			PutTipoPendenzaDominioDTO putTipoPendenzaDominioDTO = DominiConverter.getPutTipoPendenzaDominioDTO(tipoPendenzaRequest, idDominio, idTipoPendenza, user);

			DominiDAO dominiDAO = new DominiDAO(false);
			PutTipoPendenzaDominioDTOResponse putTipoPendenzaDominioDTOResponse = dominiDAO.createOrUpdateTipoPendenzaDominio(putTipoPendenzaDominioDTO);

			Status responseStatus = putTipoPendenzaDominioDTOResponse.isCreated() ?  Status.CREATED : Status.OK;

			this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_COMPLETATA, methodName);
			return this.handleResponseOk(Response.status(responseStatus),transactionId).build();
		}catch (Exception e) {
			return this.handleException(methodName, e, transactionId);
		} finally {
			this.logContext(ContextThreadLocal.get());
		}
	}

	public Response findUnitaOperative(Authentication user, UriInfo uriInfo, String idDominio, Integer pagina, Integer risultatiPerPagina, String ordinamento, String campi, Boolean abilitato, Boolean associati, String ragioneSociale, Boolean metadatiPaginazione, Boolean maxRisultati) {
		String methodName = "findUnitaOperative";
		String transactionId = ContextThreadLocal.get().getTransactionId();
		this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_IN_CORSO, methodName);
		this.setMaxRisultati(maxRisultati, metadatiPaginazione, true);
		try{
			try {
				// autorizzazione sulla API
				this.isAuthorized(user, Arrays.asList(TIPO_UTENZA.OPERATORE, TIPO_UTENZA.APPLICAZIONE), Arrays.asList(Servizio.ANAGRAFICA_CREDITORE), Arrays.asList(Diritti.LETTURA));
			}catch (NotAuthorizedException e) {
				associati = true;
			}

			ValidatoreIdentificativi validatoreId = ValidatoreIdentificativi.newInstance();
			validatoreId.validaIdDominio(Costanti.PARAM_ID_DOMINIO, idDominio);

			ValidatorFactory vf = ValidatorFactory.newInstance();
			ValidatoreUtils.validaRisultatiPerPagina(vf, Costanti.PARAMETRO_RISULTATI_PER_PAGINA, risultatiPerPagina);

			List<String> dominiAutorizzati = AuthorizationManager.getDominiAutorizzati(user);
			if(dominiAutorizzati == null)
				throw AuthorizationManager.toNotAuthorizedExceptionNessunDominioAutorizzato(user);

			if(!dominiAutorizzati.isEmpty()) {
				if(!dominiAutorizzati.contains(idDominio)) {
					throw AuthorizationManager.toNotAuthorizedException(user, Costanti.MSG_L_ENTE_CREDITORE_NON_E_TRA_QUELLI_ASSOCIATI_ALL_UTENZA);
				}
			}

			// Parametri - > DTO Input

			FindUnitaOperativeDTO listaDominiUoDTO = new FindUnitaOperativeDTO(user, idDominio);

			listaDominiUoDTO.setLimit(risultatiPerPagina);
			listaDominiUoDTO.setPagina(pagina);
			listaDominiUoDTO.setOrderBy(ordinamento);
			listaDominiUoDTO.setAbilitato(abilitato);
			if(associati != null && associati) {
				List<IdUnitaOperativa> idUnitaOperative = AuthorizationManager.getUoAutorizzate(user, idDominio);
				if(idUnitaOperative == null)
					throw AuthorizationManager.toNotAuthorizedExceptionNessunaUOAutorizzata(user);

				listaDominiUoDTO.setUnitaOperative(idUnitaOperative);
				listaDominiUoDTO.setAssociati(associati);
			}
			listaDominiUoDTO.setRagioneSociale(ragioneSociale);

			listaDominiUoDTO.setEseguiCount(metadatiPaginazione);
			listaDominiUoDTO.setEseguiCountConLimit(maxRisultati);

			// INIT DAO

			DominiDAO dominiDAO = new DominiDAO();

			// CHIAMATA AL DAO

			FindUnitaOperativeDTOResponse listaDominiUoDTOResponse = dominiDAO.findUnitaOperative(listaDominiUoDTO);

			// CONVERT TO JSON DELLA RISPOSTA

			List<it.govpay.backoffice.v1.beans.UnitaOperativa> results = new ArrayList<>();
			for(it.govpay.bd.model.UnitaOperativa uo: listaDominiUoDTOResponse.getResults()) {
				results.add(DominiConverter.toUnitaOperativaRsModel(uo));
			}

			ListaUnitaOperative response = new ListaUnitaOperative(results, this.getServicePath(uriInfo),
					listaDominiUoDTOResponse.getTotalResults(), pagina, risultatiPerPagina, this.maxRisultatiBigDecimal);

			this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_COMPLETATA, methodName);
			return this.handleResponseOk(Response.status(Status.OK).entity(response.toJSON(campi)),transactionId).build();

		}catch (Exception e) {
			return this.handleException(methodName, e, transactionId);
		} finally {
			this.logContext(ContextThreadLocal.get());
		}
	}

	public Response getUnitaOperativa(Authentication user, String idDominio, String idUnitaOperativa) {
		String methodName = "getUnitaOperativa";
		String transactionId = ContextThreadLocal.get().getTransactionId();
		this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_IN_CORSO, methodName);
		try{
			// autorizzazione sulla API
			this.isAuthorized(user, Arrays.asList(TIPO_UTENZA.OPERATORE, TIPO_UTENZA.APPLICAZIONE), Arrays.asList(Servizio.ANAGRAFICA_CREDITORE), Arrays.asList(Diritti.LETTURA));

			ValidatoreIdentificativi validatoreId = ValidatoreIdentificativi.newInstance();
			validatoreId.validaIdDominio(Costanti.PARAM_ID_DOMINIO, idDominio);
			validatoreId.validaIdUO(Costanti.PARAM_ID_UNITA_OPERATIVA, idUnitaOperativa);

			List<String> dominiAutorizzati = AuthorizationManager.getDominiAutorizzati(user);
			if(dominiAutorizzati == null)
				throw AuthorizationManager.toNotAuthorizedExceptionNessunDominioAutorizzato(user);

			if(!dominiAutorizzati.isEmpty()) {
				if(!dominiAutorizzati.contains(idDominio)) {
					throw AuthorizationManager.toNotAuthorizedException(user, Costanti.MSG_L_ENTE_CREDITORE_NON_E_TRA_QUELLI_ASSOCIATI_ALL_UTENZA);
				}
			}

			// Parametri - > DTO Input

			GetUnitaOperativaDTO getDominioUoDTO = new GetUnitaOperativaDTO(user, idDominio, idUnitaOperativa);

			// INIT DAO

			DominiDAO dominiDAO = new DominiDAO();

			// CHIAMATA AL DAO

			GetUnitaOperativaDTOResponse listaDominiUoDTOResponse = dominiDAO.getUnitaOperativa(getDominioUoDTO);

			// CONVERT TO JSON DELLA RISPOSTA

			UnitaOperativa response = DominiConverter.toUnitaOperativaRsModel(listaDominiUoDTOResponse.getUnitaOperativa());

			this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_COMPLETATA, methodName);
			return this.handleResponseOk(Response.status(Status.OK).entity(response.toJSON(null)),transactionId).build();

		}catch (Exception e) {
			return this.handleException(methodName, e, transactionId);
		} finally {
			this.logContext(ContextThreadLocal.get());
		}
	}

	public Response addUnitaOperativa(Authentication user, String idDominio, String idUnitaOperativa, java.io.InputStream is) {
		String methodName = "addUnitaOperativa";
		String transactionId = ContextThreadLocal.get().getTransactionId();
		this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_IN_CORSO, methodName);
		try(ByteArrayOutputStream baos= new ByteArrayOutputStream();){
			// salvo il json ricevuto
			IOUtils.copy(is, baos);

			// autorizzazione sulla API
			this.isAuthorized(user, Arrays.asList(TIPO_UTENZA.OPERATORE, TIPO_UTENZA.APPLICAZIONE), Arrays.asList(Servizio.ANAGRAFICA_CREDITORE), Arrays.asList(Diritti.SCRITTURA));

			String jsonRequest = baos.toString();
			UnitaOperativaPost unitaOperativaRequest= JSONSerializable.parse(jsonRequest, UnitaOperativaPost.class);

			ValidatoreIdentificativi validatoreId = ValidatoreIdentificativi.newInstance();
			validatoreId.validaIdDominio(Costanti.PARAM_ID_DOMINIO, idDominio);
			validatoreId.validaIdUO(Costanti.PARAM_ID_UNITA_OPERATIVA, idUnitaOperativa);

			unitaOperativaRequest.validate();

			List<String> dominiAutorizzati = AuthorizationManager.getDominiAutorizzati(user);
			if(dominiAutorizzati == null)
				throw AuthorizationManager.toNotAuthorizedExceptionNessunDominioAutorizzato(user);

			if(!dominiAutorizzati.isEmpty()) {
				if(!dominiAutorizzati.contains(idDominio)) {
					throw AuthorizationManager.toNotAuthorizedException(user, Costanti.MSG_L_ENTE_CREDITORE_NON_E_TRA_QUELLI_ASSOCIATI_ALL_UTENZA);
				}
			}

			PutUnitaOperativaDTO putUnitaOperativaDTO = DominiConverter.getPutUnitaOperativaDTO(unitaOperativaRequest, idDominio, idUnitaOperativa, user);

			DominiDAO dominiDAO = new DominiDAO(false);

			PutUnitaOperativaDTOResponse putUnitaOperativaDTOResponse = dominiDAO.createOrUpdateUnitaOperativa(putUnitaOperativaDTO);

			Status responseStatus = putUnitaOperativaDTOResponse.isCreated() ?  Status.CREATED : Status.OK;

			this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_COMPLETATA, methodName);
			return this.handleResponseOk(Response.status(responseStatus),transactionId).build();
		}catch (Exception e) {
			return this.handleException(methodName, e, transactionId);
		} finally {
			this.logContext(ContextThreadLocal.get());
		}
	}

	public Response getLogo(Authentication user, String idDominio) {
		String methodName = "getLogo";
		String transactionId = ContextThreadLocal.get().getTransactionId();
		this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_IN_CORSO, methodName);
		try{
			// autorizzazione sulla API
			this.isAuthorized(user, Arrays.asList(TIPO_UTENZA.OPERATORE, TIPO_UTENZA.APPLICAZIONE), Arrays.asList(Servizio.ANAGRAFICA_CREDITORE), Arrays.asList(Diritti.LETTURA));

			ValidatoreIdentificativi validatoreId = ValidatoreIdentificativi.newInstance();
			validatoreId.validaIdDominio(Costanti.PARAM_ID_DOMINIO, idDominio);

			List<String> dominiAutorizzati = AuthorizationManager.getDominiAutorizzati(user);
			if(dominiAutorizzati == null)
				throw AuthorizationManager.toNotAuthorizedExceptionNessunDominioAutorizzato(user);

			if(!dominiAutorizzati.isEmpty()) {
				if(!dominiAutorizzati.contains(idDominio)) {
					throw AuthorizationManager.toNotAuthorizedException(user, Costanti.MSG_L_ENTE_CREDITORE_NON_E_TRA_QUELLI_ASSOCIATI_ALL_UTENZA);
				}
			}

			// Parametri - > DTO Input

			GetDominioDTO getDominioDTO = new GetDominioDTO(user, idDominio);

			// INIT DAO

			DominiDAO dominiDAO = new DominiDAO();

			// CHIAMATA AL DAO

			byte[] logo = dominiDAO.getLogo(getDominioDTO);

			MimeUtil.registerMimeDetector(eu.medsea.mimeutil.detector.MagicMimeMimeDetector.class.getName());

			Collection<?> mimeTypes = MimeUtil.getMimeTypes(logo);

			String mimeType = MimeUtil.getFirstMimeType(mimeTypes.toString()).toString();

			this.logDebug(BaseController.LOG_MSG_ESECUZIONE_METODO_COMPLETATA, methodName);
			ResponseBuilder entity = Response.status(Status.OK).entity(logo);
			entity.header(Costanti.HEADER_NAME_CACHE_CONTROL, Costanti.VALUE_MAX_AGE+ GovpayConfig.getInstance().getCacheLogo().intValue());
			entity.header(Costanti.HEADER_NAME_CONTENT_TYPE, mimeType);
			return this.handleResponseOk(entity,transactionId).build();

		}catch (Exception e) {
			return this.handleException(methodName, e, transactionId);
		} finally {
			this.logContext(ContextThreadLocal.get());
		}
	}
}
