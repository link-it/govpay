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
package it.govpay.backoffice.v1.beans.converter;

import java.text.MessageFormat;

import org.apache.commons.lang3.ArrayUtils;

import it.govpay.backoffice.v1.beans.GdeEvento;
import it.govpay.backoffice.v1.beans.GdeEvento.DumpEnum;
import it.govpay.backoffice.v1.beans.GdeEvento.LogEnum;
import it.govpay.backoffice.v1.beans.GdeInterfacce;
import it.govpay.backoffice.v1.beans.GdeInterfaccia;
import it.govpay.backoffice.v1.beans.Giornale;
import it.govpay.core.exceptions.ConfigurazioneNonValidaException;
import it.govpay.core.exceptions.ValidationException;
import it.govpay.model.Connettore;

public class GiornaleConverter {

	private static final String CONFIGURAZIONE_GIORNALE_EVENTI_NON_VALIDA = "Configurazione del giornale degli eventi non valida";

	private GiornaleConverter() {}

	public static it.govpay.model.configurazione.Giornale getGiornaleDTO(Giornale giornalePost) throws ValidationException {
		it.govpay.model.configurazione.Giornale giornale = new it.govpay.model.configurazione.Giornale();

		GdeInterfacce interfacce = giornalePost.getInterfacce();

		giornale.setApiBackoffice(getGdeInterfaccia(interfacce.getApiBackoffice()));
		giornale.setApiEnte(getGdeInterfaccia(interfacce.getApiEnte()));
		giornale.setApiPagamento(getGdeInterfaccia(interfacce.getApiPagamento()));
		giornale.setApiPagoPA(getGdeInterfaccia(interfacce.getApiPagoPA()));
		giornale.setApiRagioneria(getGdeInterfaccia(interfacce.getApiRagioneria()));
		giornale.setApiPendenze(getGdeInterfaccia(interfacce.getApiPendenze()));
		giornale.setApiBackendIO(getGdeInterfaccia(interfacce.getApiBackendIO()));
		giornale.setApiMaggioliJPPA(getGdeInterfaccia(interfacce.getApiMaggioliJPPA()));

		return giornale;
	}



	private static it.govpay.model.configurazione.GdeInterfaccia getGdeInterfaccia(GdeInterfaccia gdeInterfaccia) throws ValidationException {

		it.govpay.model.configurazione.GdeInterfaccia interfaccia = new it.govpay.model.configurazione.GdeInterfaccia();

		interfaccia.setLetture(getGdeEvento(gdeInterfaccia.getLetture()));
		interfaccia.setScritture(getGdeEvento(gdeInterfaccia.getScritture()));

		return interfaccia;
	}

	private static it.govpay.model.configurazione.GdeEvento getGdeEvento(GdeEvento gdeEvento) throws ValidationException {

		it.govpay.model.configurazione.GdeEvento evento = new it.govpay.model.configurazione.GdeEvento();

		if(gdeEvento.getLog() != null) {

			LogEnum logEnum = LogEnum.fromValue(gdeEvento.getLog());

			// valore log non valido
			if(logEnum == null) {
				throw new ValidationException("log", gdeEvento.getLog(), ArrayUtils.toString(LogEnum.values()));
			}

			gdeEvento.setLog(logEnum);

			switch(logEnum) {
			case MAI:
				evento.setLog(it.govpay.model.configurazione.GdeEvento.LogEnum.MAI);
				break;
			case SEMPRE:
				evento.setLog(it.govpay.model.configurazione.GdeEvento.LogEnum.SEMPRE);
				break;
			case SOLO_ERRORE:
				evento.setLog(it.govpay.model.configurazione.GdeEvento.LogEnum.SOLO_ERRORE);
				break;
			}
		}

		if(gdeEvento.getDump() != null) {

			DumpEnum dumpEnum = DumpEnum.fromValue(gdeEvento.getDump());

			// valore dumo non valido
			if(dumpEnum == null) {
				throw new ValidationException("dump", gdeEvento.getDump(), ArrayUtils.toString(DumpEnum.values()));
			}

			gdeEvento.setDump(dumpEnum);

			switch(dumpEnum) {
			case MAI:
				evento.setDump(it.govpay.model.configurazione.GdeEvento.DumpEnum.MAI);
				break;
			case SEMPRE:
				evento.setDump(it.govpay.model.configurazione.GdeEvento.DumpEnum.SEMPRE);
				break;
			case SOLO_ERRORE:
				evento.setDump(it.govpay.model.configurazione.GdeEvento.DumpEnum.SOLO_ERRORE);
				break;
			}
		}

		return evento;
	}

	public static Giornale toRsModel(it.govpay.model.configurazione.Giornale giornale) throws ConfigurazioneNonValidaException {
		Giornale rsModel = new Giornale();

		GdeInterfacce interfacce = new GdeInterfacce();

		interfacce.setApiBackoffice(toInterfacciaRsModel("apiBackoffice", giornale.getApiBackoffice()));
		interfacce.setApiEnte(toInterfacciaRsModel("apiEnte", giornale.getApiEnte()));
		interfacce.setApiPagamento(toInterfacciaRsModel("apiPagamento", giornale.getApiPagamento()));
		interfacce.setApiPagoPA(toInterfacciaRsModel("apiPagoPA", giornale.getApiPagoPA()));
		interfacce.setApiRagioneria(toInterfacciaRsModel("apiRagioneria", giornale.getApiRagioneria()));
		interfacce.setApiPendenze(toInterfacciaRsModel("apiPendenze", giornale.getApiPendenze()));
		interfacce.setApiBackendIO(toInterfacciaRsModel("apiBackendIO", giornale.getApiBackendIO()));
		interfacce.setApiMaggioliJPPA(toInterfacciaRsModel("apiMaggioliJPPA", giornale.getApiMaggioliJPPA()));

		rsModel.setInterfacce(interfacce);

		return rsModel;
	}

	private static GdeInterfaccia toInterfacciaRsModel(String nomeInterfaccia, it.govpay.model.configurazione.GdeInterfaccia interfaccia) throws ConfigurazioneNonValidaException {
		if(interfaccia == null) {
			throw configurazioneNonValida(nomeInterfaccia, "configurazione assente");
		}

		GdeInterfaccia rsModel = new GdeInterfaccia();

		rsModel.setLetture(toEventoRsModel(nomeInterfaccia, "letture", interfaccia.getLetture()));
		rsModel.setScritture(toEventoRsModel(nomeInterfaccia, "scritture", interfaccia.getScritture()));

		return rsModel;
	}

	private static GdeEvento toEventoRsModel(String nomeInterfaccia, String nomeEvento, it.govpay.model.configurazione.GdeEvento evento) throws ConfigurazioneNonValidaException {
		if(evento == null) {
			throw configurazioneNonValida(nomeInterfaccia, MessageFormat.format("configurazione delle {0} assente", nomeEvento));
		}
		if(evento.getLog() == null) {
			throw configurazioneNonValida(nomeInterfaccia, MessageFormat.format("valore ''log'' delle {0} assente", nomeEvento));
		}
		if(evento.getDump() == null) {
			throw configurazioneNonValida(nomeInterfaccia, MessageFormat.format("valore ''dump'' delle {0} assente", nomeEvento));
		}

		GdeEvento rsModel = new GdeEvento();

		switch(evento.getLog()) {
		case MAI:
			rsModel.setLog(LogEnum.MAI);
			break;
		case SEMPRE:
			rsModel.setLog(LogEnum.SEMPRE);
			break;
		case SOLO_ERRORE:
			rsModel.setLog(LogEnum.SOLO_ERRORE);
			break;
		}

		switch(evento.getDump()) {
		case MAI:
			rsModel.setDump(DumpEnum.MAI);
			break;
		case SEMPRE:
			rsModel.setDump(DumpEnum.SEMPRE);
			break;
		case SOLO_ERRORE:
			rsModel.setDump(DumpEnum.SOLO_ERRORE);
			break;
		}

		return rsModel;
	}

	private static ConfigurazioneNonValidaException configurazioneNonValida(String nomeInterfaccia, String problema) {
		return new ConfigurazioneNonValidaException(CONFIGURAZIONE_GIORNALE_EVENTI_NON_VALIDA,
				MessageFormat.format("Interfaccia {0}: {1}.", nomeInterfaccia, problema));
	}

	private static it.govpay.model.Connettore getConnettoreGdeDTO(it.govpay.backoffice.v1.beans.ConnettoreGde connettoreGdePost) {
		Connettore connettoreGde = new it.govpay.model.Connettore();

		connettoreGde.setAbilitato(connettoreGdePost.getAbilitato());
		connettoreGde.setUrl(connettoreGdePost.getUrl());

		ConnettoriConverter.setAutenticazione(connettoreGde, connettoreGdePost.getAuth());

		return connettoreGde;
	}

	private static it.govpay.backoffice.v1.beans.ConnettoreGde toConnettoreGdeRsModel(it.govpay.model.Connettore connettoreGde) {
		it.govpay.backoffice.v1.beans.ConnettoreGde rsModel = new it.govpay.backoffice.v1.beans.ConnettoreGde();

		rsModel.setAbilitato(connettoreGde.isAbilitato());
		rsModel.setUrl(connettoreGde.getUrl());

		if(connettoreGde.getTipoAutenticazione() != null && !connettoreGde.getTipoAutenticazione().equals(it.govpay.model.Connettore.EnumAuthType.NONE)) {
			rsModel.setAuth(ConnettoriConverter.toTipoAutenticazioneRsModel(connettoreGde));
		}

		return rsModel;
	}
}
