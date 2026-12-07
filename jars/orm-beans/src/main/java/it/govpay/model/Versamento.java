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
package it.govpay.model;

import java.io.Serializable;
import java.io.UnsupportedEncodingException;
import java.math.BigDecimal;
import java.util.Date;
import java.util.Objects;

import org.apache.commons.lang3.ArrayUtils;

import it.govpay.model.exception.CodificaInesistenteException;

public class Versamento extends BasicModel {

	public static final String TIPO_VERSAMENTO_LIBERO = "LIBERO";
	
	public enum TipologiaTipoVersamento {
		SPONTANEO("SPONTANEO"),
		DOVUTO("DOVUTO");

		private String codifica;

		TipologiaTipoVersamento(String codifica) {
			this.codifica = codifica;
		}
		public String getCodifica() {
			return this.codifica;
		}

		public static TipologiaTipoVersamento toEnum(String codifica) throws CodificaInesistenteException {
			for(TipologiaTipoVersamento p : TipologiaTipoVersamento.values()){
				if(p.getCodifica().equals(codifica))
					return p;
			}
			throw new CodificaInesistenteException("Codifica inesistente per TipologiaTipoVersamento. Valore fornito [" + codifica + "] valori possibili " + ArrayUtils.toString(TipologiaTipoVersamento.values()));
		}
	}
	
	
	public static final String INCASSO_FALSE = "f";
	public static final String INCASSO_TRUE = "t";
	
	public enum StatoPagamento { PAGATO, INCASSATO, NON_PAGATO }

	public enum StatoVersamento {
		NON_ESEGUITO,
		ESEGUITO,
		PARZIALMENTE_ESEGUITO,
		ANNULLATO,
		ESEGUITO_ALTRO_CANALE,
		ANOMALO,
		ESEGUITO_SENZA_RPT,
		INCASSATO;
	}

	public enum AvvisaturaOperazione {
		CREATE("C"), UPDATE("U"), DELETE ("D");

		private String value;

		AvvisaturaOperazione(String value) {
			this.value = value;
		}
		
		public String getValue() {
			return this.value;
		}

		@Override
		public String toString() {
			return String.valueOf(this.value);
		}

		public static AvvisaturaOperazione fromValue(String text) {
			for (AvvisaturaOperazione m : AvvisaturaOperazione.values()) {
				if (String.valueOf(m.value).equals(text)) {
					return m;
				}
			}
			return null;
		}
	}
	
	public enum TipoSogliaVersamento { 
		
		ENTRO ("ENTRO"), OLTRE ("OLTRE"), SCONTATO ("SCONTATO"), RIDOTTO ("RIDOTTO");
		
		private String codifica;

		TipoSogliaVersamento(String codifica) {
			this.codifica = codifica;
		}
		public String getCodifica() {
			return this.codifica;
		}

		public static TipoSogliaVersamento toEnum(String codifica) throws CodificaInesistenteException {
			for(TipoSogliaVersamento p : TipoSogliaVersamento.values()){
				if(p.getCodifica().equals(codifica))
					return p;
			}
			throw new CodificaInesistenteException("Codifica inesistente per TipoSogliaVersamento. Valore fornito [" + codifica + "] valori possibili " + ArrayUtils.toString(TipoSogliaVersamento.values()));
		}
	}

	private static final long serialVersionUID = 1L;

	private Long id;
	private Long idUo;
	private long idDominio;
	private long idApplicazione;
	private long idTipoVersamento;
	private long idTipoVersamentoDominio;
	private Long idDocumento;
	
	private String nome;
	private String codVersamentoEnte;
	private StatoVersamento statoVersamento;
	private String descrizioneStato;
	private BigDecimal importoTotale;
	private boolean aggiornabile;
	private Date dataCreazione;
	private Date dataValidita;
	private Date dataScadenza;
	private Date dataUltimoAggiornamento;
	private Causale causaleVersamento;
	private Anagrafica anagraficaDebitore;
	private String iuvProposto;
	private String codLotto;
	private String codVersamentoLotto;
	private Integer codAnnoTributario;
	private String datiAllegati;
	private Boolean incasso;
	private String anomalie;
	private String tassonomiaAvviso;
	private String tassonomia;
	private String iuvVersamento;
	private String numeroAvviso;
	private boolean ack;
	private boolean anomalo;
	
	private String divisione;
	private String direzione;
	private String idSessione;
	private Date dataPagamento;
	private BigDecimal importoPagato;
	private BigDecimal importoIncassato;
	private StatoPagamento statoPagamento;
	private String iuvPagamento;
	private Integer numeroRata;
	private String codDocumento;
	private TipologiaTipoVersamento tipo;
	private TipoSogliaVersamento tipoSoglia;
	private Integer giorniSoglia;
	
	private Date dataNotificaAvviso;
	private Boolean avvisoNotificato;
	
	private Date avvMailDataPromemoriaScadenza;
	private Boolean avvMailPromemoriaScadenzaNotificato;
	private Date avvAppIODataPromemoriaScadenza;
	private Boolean avvAppIOPromemoriaScadenzaNotificato;
	
	private String proprieta;
	
	private Date dataUltimaModificaAca;
	private Date dataUltimaComunicazioneAca;

	private boolean sendAbilitato;
	private BigDecimal sendImportoTotale;
	private Date sendDataAggiornamento;
	private String sendNav;
	private Date dataPubblicazione;

	public Date getDataPagamento() {
		return dataPagamento;
	}
	public void setDataPagamento(Date dataPagamento) {
		this.dataPagamento = dataPagamento;
	}
	public BigDecimal getImportoPagato() {
		return importoPagato;
	}
	public void setImportoPagato(BigDecimal importoPagato) {
		this.importoPagato = importoPagato;
	}
	public BigDecimal getImportoIncassato() {
		return importoIncassato;
	}
	public void setImportoIncassato(BigDecimal importoIncassato) {
		this.importoIncassato = importoIncassato;
	}
	public StatoPagamento getStatoPagamento() {
		return statoPagamento;
	}
	public void setStatoPagamento(StatoPagamento statoPagamento) {
		this.statoPagamento = statoPagamento;
	}
	public String getIuvPagamento() {
		return iuvPagamento;
	}
	public void setIuvPagamento(String iuvPagamento) {
		this.iuvPagamento = iuvPagamento;
	}

	public String getDivisione() {
		return divisione;
	}

	public void setDivisione(String divisione) {
		this.divisione = divisione;
	}

	public String getDirezione() {
		return direzione;
	}

	public void setDirezione(String direzione) {
		this.direzione = direzione;
	}

	public String getIuvVersamento() {
		return this.iuvVersamento;
	}

	public void setIuvVersamento(String iuvVersamento) {
		this.iuvVersamento = iuvVersamento;
	}

	public String getNumeroAvviso() {
		return this.numeroAvviso;
	}

	public void setNumeroAvviso(String numeroAvviso) {
		this.numeroAvviso = numeroAvviso;
	}

	public long getIdDominio() {
		return this.idDominio;
	}

	public void setIdDominio(long idDominio) {
		this.idDominio = idDominio;
	}

	public String getNome() {
		return this.nome;
	}

	public void setNome(String nome) {
		this.nome = nome;
	}

	public Date getDataValidita() {
		return this.dataValidita;
	}

	public void setDataValidita(Date dataValidita) {
		this.dataValidita = dataValidita;
	}

	public String getTassonomiaAvviso() {
		return this.tassonomiaAvviso;
	}

	public void setTassonomiaAvviso(String tassonomiaAvviso) {
		this.tassonomiaAvviso = tassonomiaAvviso;
	}

	public String getTassonomia() {
		return this.tassonomia;
	}

	public void setTassonomia(String tassonomia) {
		this.tassonomia = tassonomia;
	}

	private String codBundlekey;
	private boolean bolloTelematico;

	@Override
	public Long getId() {
		return this.id;
	}

	public void setId(Long id) {
		this.id = id;
	}

	public Long getIdUo() {
		return this.idUo;
	}

	public void setIdUo(Long idUo) {
		this.idUo = idUo;
	}

	public long getIdApplicazione() {
		return this.idApplicazione;
	}

	public void setIdApplicazione(long idApplicazione) {
		this.idApplicazione = idApplicazione;
	}

	public String getCodVersamentoEnte() {
		return this.codVersamentoEnte;
	}

	public void setCodVersamentoEnte(String codVersamentoEnte) {
		this.codVersamentoEnte = codVersamentoEnte;
	}

	public StatoVersamento getStatoVersamento() {
		return this.statoVersamento;
	}

	public void setStatoVersamento(StatoVersamento statoVersamento) {
		this.statoVersamento = statoVersamento;
	}

	public String getDescrizioneStato() {
		return this.descrizioneStato;
	}

	public void setDescrizioneStato(String descrizioneStato) {
		this.descrizioneStato = descrizioneStato;
	}

	public BigDecimal getImportoTotale() {
		return this.importoTotale;
	}

	public void setImportoTotale(BigDecimal importoTotale) {
		this.importoTotale = importoTotale;
	}

	public boolean isAggiornabile() {
		return this.aggiornabile;
	}

	public void setAggiornabile(boolean aggiornabile) {
		this.aggiornabile = aggiornabile;
	}

	public Date getDataCreazione() {
		return this.dataCreazione;
	}

	public void setDataCreazione(Date dataCreazione) {
		this.dataCreazione = dataCreazione;
	}

	public Date getDataScadenza() {
		return this.dataScadenza;
	}

	public void setDataScadenza(Date dataScadenza) {
		this.dataScadenza = dataScadenza;
	}

	public Date getDataUltimoAggiornamento() {
		return this.dataUltimoAggiornamento;
	}

	public void setDataUltimoAggiornamento(Date dataUltimoAggiornamento) {
		this.dataUltimoAggiornamento = dataUltimoAggiornamento;
	}

	public Anagrafica getAnagraficaDebitore() {
		return this.anagraficaDebitore;
	}

	public void setAnagraficaDebitore(Anagrafica anagraficaDebitore) {
		this.anagraficaDebitore = anagraficaDebitore;
	}

	public String getCodBundlekey() {
		return this.codBundlekey;
	}

	public void setCodBundlekey(String codBundlekey) {
		this.codBundlekey = codBundlekey;
	}

	public Causale getCausaleVersamento() {
		return this.causaleVersamento;
	}

	public void setCausaleVersamento(Causale causaleVersamento) {
		this.causaleVersamento = causaleVersamento;
	}

	public void setCausaleVersamento(String causaleVersamento) throws UnsupportedEncodingException {
		this.causaleVersamento = Versamento.toCausale(causaleVersamento);
	}

	public interface Causale extends Serializable {
		public String getSimple() throws UnsupportedEncodingException;
	}

	public class CausaleSemplice implements Causale {
		private static final long serialVersionUID = 1L;
		private String causale;

		@Override
		public String getSimple() throws UnsupportedEncodingException {
			return this.getCausale();
		}

		public void setCausale(String causale) {
			this.causale = causale;
		}

		public String getCausale() {
			return this.causale;
		}

		@Override
		public String toString() {
			return this.causale;
		}

	}

	/**
	 * La causale e' salvata in chiaro nella colonna causale_versamento: un valore assente o
	 * vuoto non ha causale.
	 */
	public static Causale toCausale(String causaleVersamento) {
		if(causaleVersamento == null || causaleVersamento.trim().isEmpty())
			return null;

		CausaleSemplice causale = new Versamento().new CausaleSemplice();
		causale.setCausale(causaleVersamento);
		return causale;
	}

	public boolean isBolloTelematico() {
		return this.bolloTelematico;
	}

	public void setBolloTelematico(boolean bolloTelematico) {
		this.bolloTelematico = bolloTelematico;
	}

	public String getIuvProposto() {
		return this.iuvProposto;
	}

	public void setIuvProposto(String iuvProposto) {
		this.iuvProposto = iuvProposto;
	}

	public String getCodLotto() {
		return this.codLotto;
	}

	public void setCodLotto(String codLotto) {
		this.codLotto = codLotto;
	}

	public String getCodVersamentoLotto() {
		return this.codVersamentoLotto;
	}

	public void setCodVersamentoLotto(String codVersamentoLotto) {
		this.codVersamentoLotto = codVersamentoLotto;
	}

	public Integer getCodAnnoTributario() {
		return this.codAnnoTributario;
	}

	public void setCodAnnoTributario(Integer codAnnoTributario) {
		this.codAnnoTributario = codAnnoTributario;
	}

	public String getDatiAllegati() {
		return this.datiAllegati;
	}

	public void setDatiAllegati(String datiAllegati) {
		this.datiAllegati = datiAllegati;
	}

	public Boolean getIncasso() {
		return this.incasso;
	}

	public void setIncasso(Boolean incasso) {
		this.incasso = incasso;
	}

	public String getAnomalie() {
		return this.anomalie;
	}

	public void setAnomalie(String anomalie) {
		this.anomalie = anomalie;
	}

	public boolean isAck() {
		return this.ack;
	}
	public void setAck(boolean ack) {
		this.ack = ack;
	}

	public boolean isAnomalo() {
		return anomalo;
	}

	public void setAnomalo(boolean anomalo) {
		this.anomalo = anomalo;
	}
	
	public long getIdTipoVersamento() {
		return idTipoVersamento;
	}

	public void setIdTipoVersamento(long idTipoVersamento) {
		this.idTipoVersamento = idTipoVersamento;
	}

	/**
	 * Confronto numerico fra due importi: BigDecimal.equals considera anche la scala, quindi
	 * 100.00 e 100.0 risulterebbero diversi pur rappresentando lo stesso importo.
	 * Mantiene la tolleranza ai null di Objects.equals.
	 */
	private static boolean sameImporto(BigDecimal importo, BigDecimal altroImporto) {
		if(importo == null || altroImporto == null)
			return importo == altroImporto;

		return importo.compareTo(altroImporto) == 0;
	}

	public boolean checkEsecuzioneUpdate(Versamento oldVersamento) {

		boolean equals =
				Objects.equals(this.getDataScadenza(), oldVersamento.getDataScadenza()) &&
				Objects.equals(this.getDataValidita(), oldVersamento.getDataValidita()) &&
				Objects.equals(this.getStatoVersamento(), oldVersamento.getStatoVersamento()) &&
				sameImporto(this.getImportoTotale(), oldVersamento.getImportoTotale()) &&
				Objects.equals(this.getNumeroAvviso(), oldVersamento.getNumeroAvviso()) && 
				Objects.equals(this.getCausaleVersamento(), oldVersamento.getCausaleVersamento());
		
		return !equals;
	}

	public long getIdTipoVersamentoDominio() {
		return idTipoVersamentoDominio;
	}

	public void setIdTipoVersamentoDominio(long idTipoVersamentoDominio) {
		this.idTipoVersamentoDominio = idTipoVersamentoDominio;
	}

	public String getIdSessione() {
		return idSessione;
	}

	public void setIdSessione(String idSessione) {
		this.idSessione = idSessione;
	}
	public Integer getNumeroRata() {
		return numeroRata;
	}
	public void setNumeroRata(Integer numeroRata) {
		this.numeroRata = numeroRata;
	}
	public Long getIdDocumento() {
		return idDocumento;
	}
	public void setIdDocumento(Long idDocumento) {
		this.idDocumento = idDocumento;
	}
	public String getCodDocumento() {
		return codDocumento;
	}
	public void setCodDocumento(String codDocumento) {
		this.codDocumento = codDocumento;
	}
	public TipologiaTipoVersamento getTipo() {
		return tipo;
	}
	public void setTipo(TipologiaTipoVersamento tipo) {
		this.tipo = tipo;
	}
	public Date getDataNotificaAvviso() {
		return dataNotificaAvviso;
	}
	public void setDataNotificaAvviso(Date dataNotificaAvviso) {
		this.dataNotificaAvviso = dataNotificaAvviso;
	}
	public Boolean getAvvisoNotificato() {
		return avvisoNotificato;
	}
	public void setAvvisoNotificato(Boolean avvisoNotificato) {
		this.avvisoNotificato = avvisoNotificato;
	}
	public Date getAvvMailDataPromemoriaScadenza() {
		return avvMailDataPromemoriaScadenza;
	}
	public void setAvvMailDataPromemoriaScadenza(Date avvMailDataPromemoriaScadenza) {
		this.avvMailDataPromemoriaScadenza = avvMailDataPromemoriaScadenza;
	}
	public Boolean getAvvMailPromemoriaScadenzaNotificato() {
		return avvMailPromemoriaScadenzaNotificato;
	}
	public void setAvvMailPromemoriaScadenzaNotificato(Boolean avvMailPromemoriaScadenzaNotificato) {
		this.avvMailPromemoriaScadenzaNotificato = avvMailPromemoriaScadenzaNotificato;
	}
	public Date getAvvAppIODataPromemoriaScadenza() {
		return avvAppIODataPromemoriaScadenza;
	}
	public void setAvvAppIODataPromemoriaScadenza(Date avvAppIODataPromemoriaScadenza) {
		this.avvAppIODataPromemoriaScadenza = avvAppIODataPromemoriaScadenza;
	}
	public Boolean getAvvAppIOPromemoriaScadenzaNotificato() {
		return avvAppIOPromemoriaScadenzaNotificato;
	}
	public void setAvvAppIOPromemoriaScadenzaNotificato(Boolean avvAppIOPromemoriaScadenzaNotificato) {
		this.avvAppIOPromemoriaScadenzaNotificato = avvAppIOPromemoriaScadenzaNotificato;
	}
	public TipoSogliaVersamento getTipoSoglia() {
		return tipoSoglia;
	}
	public void setTipoSoglia(TipoSogliaVersamento tipoSoglia) {
		this.tipoSoglia = tipoSoglia;
	}
	public Integer getGiorniSoglia() {
		return giorniSoglia;
	}
	public void setGiorniSoglia(Integer giorniSoglia) {
		this.giorniSoglia = giorniSoglia;
	}
	public String getProprieta() {
		return proprieta;
	}
	public void setProprieta(String proprieta) {
		this.proprieta = proprieta;
	}
	public Date getDataUltimaModificaAca() {
		return dataUltimaModificaAca;
	}
	public void setDataUltimaModificaAca(Date dataUltimaModificaAca) {
		this.dataUltimaModificaAca = dataUltimaModificaAca;
	}
	public Date getDataUltimaComunicazioneAca() {
		return dataUltimaComunicazioneAca;
	}
	public void setDataUltimaComunicazioneAca(Date dataUltimaComunicazioneAca) {
		this.dataUltimaComunicazioneAca = dataUltimaComunicazioneAca;
	}
	public boolean isSendAbilitato() {
		return sendAbilitato;
	}
	public void setSendAbilitato(boolean sendAbilitato) {
		this.sendAbilitato = sendAbilitato;
	}
	public BigDecimal getSendImportoTotale() {
		return sendImportoTotale;
	}
	public void setSendImportoTotale(BigDecimal sendImportoTotale) {
		this.sendImportoTotale = sendImportoTotale;
	}
	public Date getSendDataAggiornamento() {
		return sendDataAggiornamento;
	}
	public void setSendDataAggiornamento(Date sendDataAggiornamento) {
		this.sendDataAggiornamento = sendDataAggiornamento;
	}
	public String getSendNav() {
		return sendNav;
	}
	public void setSendNav(String sendNav) {
		this.sendNav = sendNav;
	}
	public Date getDataPubblicazione() {
		return dataPubblicazione;
	}
	public void setDataPubblicazione(Date dataPubblicazione) {
		this.dataPubblicazione = dataPubblicazione;
	}
}
