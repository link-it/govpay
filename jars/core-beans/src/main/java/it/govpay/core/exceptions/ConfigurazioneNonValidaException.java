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
package it.govpay.core.exceptions;

/**
 * Configurazione salvata sul sistema non valida o incompleta: l'errore e' del dato
 * memorizzato e non della richiesta, per questo viene restituito come errore interno (500).
 */
public class ConfigurazioneNonValidaException extends BaseExceptionV1 {

	private static final long serialVersionUID = 1L;

	public ConfigurazioneNonValidaException(String message, String cause) {
		super(message, "500000", cause, CategoriaEnum.INTERNO);
	}

	@Override
	public int getTransportErrorCode() {
		return 500;
	}
}
