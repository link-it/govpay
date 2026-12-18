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
package it.govpay.backoffice.utils.validazione.semantica;

import java.nio.charset.StandardCharsets;
import java.util.Arrays;
import java.util.Calendar;
import java.util.HashMap;
import java.util.Map;

import org.apache.commons.lang3.StringUtils;

import it.govpay.bd.model.Dominio;
import it.govpay.core.exceptions.UnprocessableEntityException;
import it.govpay.core.exceptions.ValidationException;
import it.govpay.core.utils.GovpayConfig;
import it.govpay.core.utils.PagamentoContext;
import it.govpay.core.utils.validator.IValidable;
import it.govpay.core.utils.validator.ValidatorFactory;
import it.govpay.stampe.pdf.LogoEnte;
import it.govpay.stampe.pdf.LogoEnteNonStampabileException;

public class DominioValidator implements IValidable {

	private final Dominio dominio;
	private final byte[] logoAttuale;

	public DominioValidator(Dominio dominio) {
		this(dominio, null);
	}

	/**
	 * @param logoAttuale il logo gia' salvato per il dominio: se la richiesta lo ripropone invariato non viene verificato di nuovo
	 */
	public DominioValidator(Dominio dominio, byte[] logoAttuale) {
		this.dominio = dominio;
		this.logoAttuale = logoAttuale;
	}

	@Override
	public void validate() throws ValidationException {
		//donothing
	}

	public void validazioneSemantica() throws UnprocessableEntityException {
		ValidatorFactory vf = ValidatorFactory.newInstance();

		// Dominio pluri-intermediato deve avere codice segregazione
		if(this.dominio.getAuxDigit() == 3 && this.dominio.getSegregationCode() == null) {
			throw new UnprocessableEntityException("Il campo segregationCode non deve essere vuoto.");
		}

		// validazione semantica della string iuv prefix
		if(StringUtils.isNotEmpty(this.dominio.getIuvPrefix())) {
			Map<String,String> props = new HashMap<>();

			// Applicazione inserisco la dimensione massima 4 caratteri
			props.put(PagamentoContext.codApplicazioneIuvKey, "1111");

			// UO inserisco la dimensione massima 4 caratteri
			props.put(PagamentoContext.codUoBeneficiariaKey, "2222");

			// Tributo inserisco la dimensione massima 4 caratter
			props.put(PagamentoContext.codificaIuvKey, "3333");

			// Tipo Pendenza inserisco la dimensione massima 4 Caratteri
			props.put(PagamentoContext.codificaTipoPendenzaIuvKey, "3333");

			Calendar now = Calendar.getInstance();
			int year = now.get(Calendar.YEAR);

			props.put(PagamentoContext.anno4, year + "");
			props.put(PagamentoContext.anno2, year%100 + "");

			String prefix = GovpayConfig.getInstance().getDefaultCustomIuvGenerator().buildPrefix(null, this.dominio.getIuvPrefix(), props);

			// check del risultato:
			// deve essere solo numerico e non lungo piu' di 18 caratteri
			try {
				vf.getValidator("iuvPrefix", prefix).maxLength(18).pattern("(^([0-9]){1,13}$)");
			} catch (ValidationException ve) {
				throw new UnprocessableEntityException("Il pattern indicato realizza prefissi troppo lunghi: " + prefix);
			}
		}

		// il logo deve poter essere stampato negli avvisi e nelle ricevute (Issue #902)
		byte[] logo = this.dominio.getLogo();
		if(logo != null && logo.length > 0 && !Arrays.equals(logo, this.logoAttuale)) {
			try {
				LogoEnte.verifica(new String(logo, StandardCharsets.UTF_8));
			} catch (LogoEnteNonStampabileException e) {
				throw new UnprocessableEntityException("Il logo non e' utilizzabile nella stampa degli avvisi: " + e.getMessage() + ".", e);
			}
		}
	}
}
