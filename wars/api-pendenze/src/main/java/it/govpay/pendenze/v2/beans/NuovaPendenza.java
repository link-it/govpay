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
package it.govpay.pendenze.v2.beans;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.Date;
import java.util.List;
import java.util.Objects;

import com.fasterxml.jackson.annotation.JsonIgnore;
import com.fasterxml.jackson.annotation.JsonProperty;

import it.govpay.core.beans.JSONSerializable;
import it.govpay.core.exceptions.ValidationException;
import it.govpay.core.utils.validator.IValidable;
import it.govpay.core.utils.validator.ValidatorFactory;
import it.govpay.core.utils.validator.ValidatoreIdentificativi;
import it.govpay.core.utils.validator.ValidatoreUtils;
@com.fasterxml.jackson.annotation.JsonPropertyOrder({
"idTipoPendenza",
"idDominio",
"idUnitaOperativa",
"causale",
"soggettoPagatore",
"importo",
"numeroAvviso",
"tassonomia",
"tassonomiaAvviso",
"direzione",
"divisione",
"dataValidita",
"dataScadenza",
"dataPubblicazione",
"annoRiferimento",
"cartellaPagamento",
"datiAllegati",
"documento",
"dataNotificaAvviso",
"dataPromemoriaScadenza",
"proprieta",
"sendAbilitato",
"sendNav",
"voci",
"allegati",
})
public class NuovaPendenza extends JSONSerializable implements IValidable {

  @JsonProperty("idTipoPendenza")
  private String idTipoPendenza = null;

  @JsonProperty("idDominio")
  private String idDominio = null;

  @JsonProperty("idUnitaOperativa")
  private String idUnitaOperativa = null;

  @JsonProperty("causale")
  private String causale = null;

  @JsonProperty("soggettoPagatore")
  private Soggetto soggettoPagatore = null;

  @JsonProperty("importo")
  private BigDecimal importo = null;

  @JsonProperty("numeroAvviso")
  private String numeroAvviso = null;

  @JsonProperty("tassonomia")
  private String tassonomia = null;

  @JsonIgnore
  private TassonomiaAvviso tassonomiaAvvisoEnum = null;

  @JsonProperty("tassonomiaAvviso")
  private String tassonomiaAvviso = null;

  @JsonProperty("direzione")
  private String direzione = null;

  @JsonProperty("divisione")
  private String divisione = null;

  @JsonProperty("dataValidita")
  private Date dataValidita = null;

  @JsonProperty("dataScadenza")
  private Date dataScadenza = null;

  @JsonProperty("dataPubblicazione")
  private Date dataPubblicazione = null;

  @JsonProperty("annoRiferimento")
  private BigDecimal annoRiferimento = null;

  @JsonProperty("cartellaPagamento")
  private String cartellaPagamento = null;

  @JsonProperty("datiAllegati")
  private Object datiAllegati = null;

  @JsonProperty("documento")
  private NuovoDocumento documento = null;

  @JsonProperty("dataNotificaAvviso")
  private Date dataNotificaAvviso = null;

  @JsonProperty("dataPromemoriaScadenza")
  private Date dataPromemoriaScadenza = null;

  @JsonProperty("proprieta")
  private ProprietaPendenza proprieta = null;

  @JsonProperty("sendAbilitato")
  private Boolean sendAbilitato = Boolean.FALSE;

  @JsonProperty("sendNav")
  private String sendNav = null;

  @JsonProperty("voci")
  private List<NuovaVocePendenza> voci = new ArrayList<>();

  @JsonProperty("allegati")
  private List<NuovoAllegatoPendenza> allegati = null;

  /**
   * Identificativo della tipologia pendenza
   **/
  public NuovaPendenza idTipoPendenza(String idTipoPendenza) {
    this.idTipoPendenza = idTipoPendenza;
    return this;
  }

  @JsonProperty("idTipoPendenza")
  public String getIdTipoPendenza() {
    return idTipoPendenza;
  }
  public void setIdTipoPendenza(String idTipoPendenza) {
    this.idTipoPendenza = idTipoPendenza;
  }

  /**
   * Identificativo del dominio creditore
   **/
  public NuovaPendenza idDominio(String idDominio) {
    this.idDominio = idDominio;
    return this;
  }

  @JsonProperty("idDominio")
  public String getIdDominio() {
    return idDominio;
  }
  public void setIdDominio(String idDominio) {
    this.idDominio = idDominio;
  }

  /**
   * Identificativo dell'unita' operativa
   **/
  public NuovaPendenza idUnitaOperativa(String idUnitaOperativa) {
    this.idUnitaOperativa = idUnitaOperativa;
    return this;
  }

  @JsonProperty("idUnitaOperativa")
  public String getIdUnitaOperativa() {
    return idUnitaOperativa;
  }
  public void setIdUnitaOperativa(String idUnitaOperativa) {
    this.idUnitaOperativa = idUnitaOperativa;
  }

  /**
   * Descrizione della pendenza
   **/
  public NuovaPendenza causale(String causale) {
    this.causale = causale;
    return this;
  }

  @JsonProperty("causale")
  public String getCausale() {
    return causale;
  }
  public void setCausale(String causale) {
    this.causale = causale;
  }

  /**
   **/
  public NuovaPendenza soggettoPagatore(Soggetto soggettoPagatore) {
    this.soggettoPagatore = soggettoPagatore;
    return this;
  }

  @JsonProperty("soggettoPagatore")
  public Soggetto getSoggettoPagatore() {
    return soggettoPagatore;
  }
  public void setSoggettoPagatore(Soggetto soggettoPagatore) {
    this.soggettoPagatore = soggettoPagatore;
  }

  /**
   * Importo della pendenza. Deve corrispondere alla somma delle singole voci.
   **/
  public NuovaPendenza importo(BigDecimal importo) {
    this.importo = importo;
    return this;
  }

  @JsonProperty("importo")
  public BigDecimal getImporto() {
    return importo;
  }
  public void setImporto(BigDecimal importo) {
    this.importo = importo;
  }

  /**
   * Identificativo univoco versamento, assegnato se pagabile da psp
   **/
  public NuovaPendenza numeroAvviso(String numeroAvviso) {
    this.numeroAvviso = numeroAvviso;
    return this;
  }

  @JsonProperty("numeroAvviso")
  public String getNumeroAvviso() {
    return numeroAvviso;
  }
  public void setNumeroAvviso(String numeroAvviso) {
    this.numeroAvviso = numeroAvviso;
  }

  /**
   * Macro categoria della pendenza secondo la classificazione del creditore
   **/
  public NuovaPendenza tassonomia(String tassonomia) {
    this.tassonomia = tassonomia;
    return this;
  }

  @JsonProperty("tassonomia")
  public String getTassonomia() {
    return tassonomia;
  }
  public void setTassonomia(String tassonomia) {
    this.tassonomia = tassonomia;
  }

  /**
   **/
  public NuovaPendenza tassonomiaAvvisoEnum(TassonomiaAvviso tassonomiaAvviso) {
   this.tassonomiaAvvisoEnum = tassonomiaAvviso;
   return this;
  }

  public TassonomiaAvviso getTassonomiaAvvisoEnum() {
    return this.tassonomiaAvvisoEnum;
  }
  public void setTassonomiaAvvisoEnum(TassonomiaAvviso tassonomiaAvviso) {
    this.tassonomiaAvvisoEnum = tassonomiaAvviso;
  }

  /**
   **/
  public NuovaPendenza tassonomiaAvviso(String tassonomiaAvviso) {
    this.setTassonomiaAvviso(tassonomiaAvviso);
    return this;
  }

  @JsonProperty("tassonomiaAvviso")
  public String getTassonomiaAvviso() {
    return this.tassonomiaAvviso;
  }
  public void setTassonomiaAvviso(String tassonomiaAvviso) {
    this.tassonomiaAvviso = tassonomiaAvviso;
  }

  /**
   * Identificativo della direzione interna all'ente creditore
   **/
  public NuovaPendenza direzione(String direzione) {
    this.direzione = direzione;
    return this;
  }

  @JsonProperty("direzione")
  public String getDirezione() {
    return direzione;
  }
  public void setDirezione(String direzione) {
    this.direzione = direzione;
  }

  /**
   * Identificativo della divisione interna all'ente creditore
   **/
  public NuovaPendenza divisione(String divisione) {
    this.divisione = divisione;
    return this;
  }

  @JsonProperty("divisione")
  public String getDivisione() {
    return divisione;
  }
  public void setDivisione(String divisione) {
    this.divisione = divisione;
  }

  /**
   * Data di validita dei dati della pendenza, decorsa la quale la pendenza può subire variazioni.
   **/
  public NuovaPendenza dataValidita(Date dataValidita) {
    this.dataValidita = dataValidita;
    return this;
  }

  @JsonProperty("dataValidita")
  public Date getDataValidita() {
    return dataValidita;
  }
  public void setDataValidita(Date dataValidita) {
    this.dataValidita = dataValidita;
  }

  /**
   * Data di scadenza della pendenza, decorsa la quale non è più pagabile.
   **/
  public NuovaPendenza dataScadenza(Date dataScadenza) {
    this.dataScadenza = dataScadenza;
    return this;
  }

  @JsonProperty("dataScadenza")
  public Date getDataScadenza() {
    return dataScadenza;
  }
  public void setDataScadenza(Date dataScadenza) {
    this.dataScadenza = dataScadenza;
  }

  /**
   * Data da cui l'avviso risulta pubblicato: prima non e' pagabile ne' visibile ad accessi anonimi o di terzi
   **/
  public NuovaPendenza dataPubblicazione(Date dataPubblicazione) {
    this.dataPubblicazione = dataPubblicazione;
    return this;
  }

  @JsonProperty("dataPubblicazione")
  public Date getDataPubblicazione() {
    return dataPubblicazione;
  }
  public void setDataPubblicazione(Date dataPubblicazione) {
    this.dataPubblicazione = dataPubblicazione;
  }

  /**
   * Anno di riferimento della pendenza
   **/
  public NuovaPendenza annoRiferimento(BigDecimal annoRiferimento) {
    this.annoRiferimento = annoRiferimento;
    return this;
  }

  @JsonProperty("annoRiferimento")
  public BigDecimal getAnnoRiferimento() {
    return annoRiferimento;
  }
  public void setAnnoRiferimento(BigDecimal annoRiferimento) {
    this.annoRiferimento = annoRiferimento;
  }

  /**
   * Identificativo della cartella di pagamento a cui afferisce la pendenza
   **/
  public NuovaPendenza cartellaPagamento(String cartellaPagamento) {
    this.cartellaPagamento = cartellaPagamento;
    return this;
  }

  @JsonProperty("cartellaPagamento")
  public String getCartellaPagamento() {
    return cartellaPagamento;
  }
  public void setCartellaPagamento(String cartellaPagamento) {
    this.cartellaPagamento = cartellaPagamento;
  }

  /**
   * Dati applicativi allegati dal gestionale secondo un formato proprietario.
   **/
  public NuovaPendenza datiAllegati(Object datiAllegati) {
    this.datiAllegati = datiAllegati;
    return this;
  }

  @JsonProperty("datiAllegati")
  public Object getDatiAllegati() {
    return datiAllegati;
  }
  public void setDatiAllegati(Object datiAllegati) {
    this.datiAllegati = datiAllegati;
  }

  /**
   **/
  public NuovaPendenza documento(NuovoDocumento documento) {
    this.documento = documento;
    return this;
  }

  @JsonProperty("documento")
  public NuovoDocumento getDocumento() {
    return documento;
  }
  public void setDocumento(NuovoDocumento documento) {
    this.documento = documento;
  }

  /**
   * Data in cui inviare il promemoria di pagamento.
   **/
  public NuovaPendenza dataNotificaAvviso(Date dataNotificaAvviso) {
    this.dataNotificaAvviso = dataNotificaAvviso;
    return this;
  }

  @JsonProperty("dataNotificaAvviso")
  public Date getDataNotificaAvviso() {
    return dataNotificaAvviso;
  }
  public void setDataNotificaAvviso(Date dataNotificaAvviso) {
    this.dataNotificaAvviso = dataNotificaAvviso;
  }

  /**
   * Data in cui inviare il promemoria di scadenza della pendenza.
   **/
  public NuovaPendenza dataPromemoriaScadenza(Date dataPromemoriaScadenza) {
    this.dataPromemoriaScadenza = dataPromemoriaScadenza;
    return this;
  }

  @JsonProperty("dataPromemoriaScadenza")
  public Date getDataPromemoriaScadenza() {
    return dataPromemoriaScadenza;
  }
  public void setDataPromemoriaScadenza(Date dataPromemoriaScadenza) {
    this.dataPromemoriaScadenza = dataPromemoriaScadenza;
  }

  /**
   **/
  public NuovaPendenza proprieta(ProprietaPendenza proprieta) {
    this.proprieta = proprieta;
    return this;
  }

  @JsonProperty("proprieta")
  public ProprietaPendenza getProprieta() {
    return proprieta;
  }
  public void setProprieta(ProprietaPendenza proprieta) {
    this.proprieta = proprieta;
  }

  /**
   * Indica se per questa pendenza e' prevista l'attualizzazione dell'importo con le spese di notifica SEND
   **/
  public NuovaPendenza sendAbilitato(Boolean sendAbilitato) {
    this.sendAbilitato = sendAbilitato;
    return this;
  }

  @JsonProperty("sendAbilitato")
  public Boolean getSendAbilitato() {
    return sendAbilitato;
  }
  public void setSendAbilitato(Boolean sendAbilitato) {
    this.sendAbilitato = sendAbilitato;
  }

  /**
   * NAV dell'avviso notificato su SEND, da usare per l'attualizzazione delle spese di notifica al posto del numero avviso della pendenza
   **/
  public NuovaPendenza sendNav(String sendNav) {
    this.sendNav = sendNav;
    return this;
  }

  @JsonProperty("sendNav")
  public String getSendNav() {
    return sendNav;
  }
  public void setSendNav(String sendNav) {
    this.sendNav = sendNav;
  }

  /**
   **/
  public NuovaPendenza voci(List<NuovaVocePendenza> voci) {
    this.voci = voci;
    return this;
  }

  @JsonProperty("voci")
  public List<NuovaVocePendenza> getVoci() {
    return voci;
  }
  public void setVoci(List<NuovaVocePendenza> voci) {
    this.voci = voci;
  }

  /**
   **/
  public NuovaPendenza allegati(List<NuovoAllegatoPendenza> allegati) {
    this.allegati = allegati;
    return this;
  }

  @JsonProperty("allegati")
  public List<NuovoAllegatoPendenza> getAllegati() {
    return allegati;
  }
  public void setAllegati(List<NuovoAllegatoPendenza> allegati) {
    this.allegati = allegati;
  }

  @Override
  public boolean equals(java.lang.Object o) {
    if (this == o) {
      return true;
    }
    if (o == null || getClass() != o.getClass()) {
      return false;
    }
    NuovaPendenza nuovaPendenza = (NuovaPendenza) o;
    return Objects.equals(idTipoPendenza, nuovaPendenza.idTipoPendenza) &&
        Objects.equals(idDominio, nuovaPendenza.idDominio) &&
        Objects.equals(idUnitaOperativa, nuovaPendenza.idUnitaOperativa) &&
        Objects.equals(causale, nuovaPendenza.causale) &&
        Objects.equals(soggettoPagatore, nuovaPendenza.soggettoPagatore) &&
        Objects.equals(importo, nuovaPendenza.importo) &&
        Objects.equals(numeroAvviso, nuovaPendenza.numeroAvviso) &&
        Objects.equals(tassonomia, nuovaPendenza.tassonomia) &&
        Objects.equals(tassonomiaAvviso, nuovaPendenza.tassonomiaAvviso) &&
        Objects.equals(direzione, nuovaPendenza.direzione) &&
        Objects.equals(divisione, nuovaPendenza.divisione) &&
        Objects.equals(dataValidita, nuovaPendenza.dataValidita) &&
        Objects.equals(dataScadenza, nuovaPendenza.dataScadenza) &&
        Objects.equals(dataPubblicazione, nuovaPendenza.dataPubblicazione) &&
        Objects.equals(annoRiferimento, nuovaPendenza.annoRiferimento) &&
        Objects.equals(cartellaPagamento, nuovaPendenza.cartellaPagamento) &&
        Objects.equals(datiAllegati, nuovaPendenza.datiAllegati) &&
        Objects.equals(documento, nuovaPendenza.documento) &&
        Objects.equals(dataNotificaAvviso, nuovaPendenza.dataNotificaAvviso) &&
        Objects.equals(dataPromemoriaScadenza, nuovaPendenza.dataPromemoriaScadenza) &&
        Objects.equals(proprieta, nuovaPendenza.proprieta) &&
        Objects.equals(sendAbilitato, nuovaPendenza.sendAbilitato) &&
        Objects.equals(sendNav, nuovaPendenza.sendNav) &&
        Objects.equals(voci, nuovaPendenza.voci) &&
        Objects.equals(allegati, nuovaPendenza.allegati);
  }

  @Override
  public int hashCode() {
    return Objects.hash(idTipoPendenza, idDominio, idUnitaOperativa, causale, soggettoPagatore, importo, numeroAvviso, tassonomia, tassonomiaAvviso, direzione, divisione, dataValidita, dataScadenza, dataPubblicazione, annoRiferimento, cartellaPagamento, datiAllegati, documento, dataNotificaAvviso, dataPromemoriaScadenza, proprieta, sendAbilitato, sendNav, voci, allegati);
  }

  public static NuovaPendenza parse(String json) throws it.govpay.core.exceptions.IOException {
    return parse(json, NuovaPendenza.class);
  }

  @Override
  public String getJsonIdFilter() {
    return "nuovaPendenza";
  }

  @Override
  public String toString() {
    StringBuilder sb = new StringBuilder();
    sb.append("class NuovaPendenza {\n");

    sb.append("    idTipoPendenza: ").append(toIndentedString(idTipoPendenza)).append('\n');
    sb.append("    idDominio: ").append(toIndentedString(idDominio)).append('\n');
    sb.append("    idUnitaOperativa: ").append(toIndentedString(idUnitaOperativa)).append('\n');
    sb.append("    causale: ").append(toIndentedString(causale)).append('\n');
    sb.append("    soggettoPagatore: ").append(toIndentedString(soggettoPagatore)).append('\n');
    sb.append("    importo: ").append(toIndentedString(importo)).append('\n');
    sb.append("    numeroAvviso: ").append(toIndentedString(numeroAvviso)).append('\n');
    sb.append("    tassonomia: ").append(toIndentedString(tassonomia)).append('\n');
    sb.append("    tassonomiaAvviso: ").append(toIndentedString(tassonomiaAvviso)).append('\n');
    sb.append("    direzione: ").append(toIndentedString(direzione)).append('\n');
    sb.append("    divisione: ").append(toIndentedString(divisione)).append('\n');
    sb.append("    dataValidita: ").append(toIndentedString(dataValidita)).append('\n');
    sb.append("    dataScadenza: ").append(toIndentedString(dataScadenza)).append('\n');
    sb.append("    dataPubblicazione: ").append(toIndentedString(dataPubblicazione)).append('\n');
    sb.append("    annoRiferimento: ").append(toIndentedString(annoRiferimento)).append('\n');
    sb.append("    cartellaPagamento: ").append(toIndentedString(cartellaPagamento)).append('\n');
    sb.append("    datiAllegati: ").append(toIndentedString(datiAllegati)).append('\n');
    sb.append("    documento: ").append(toIndentedString(documento)).append('\n');
    sb.append("    dataNotificaAvviso: ").append(toIndentedString(dataNotificaAvviso)).append('\n');
    sb.append("    dataPromemoriaScadenza: ").append(toIndentedString(dataPromemoriaScadenza)).append('\n');
    sb.append("    proprieta: ").append(toIndentedString(proprieta)).append('\n');
    sb.append("    sendAbilitato: ").append(toIndentedString(sendAbilitato)).append('\n');
    sb.append("    sendNav: ").append(toIndentedString(sendNav)).append('\n');
    sb.append("    voci: ").append(toIndentedString(voci)).append('\n');
    sb.append("    allegati: ").append(toIndentedString(allegati)).append('\n');
    sb.append("}");
    return sb.toString();
  }

  /**
   * Convert the given object to string with each line indented by 4 spaces
   * (except the first line).
   */
  private String toIndentedString(java.lang.Object o) {
    if (o == null) {
      return "null";
    }
    return o.toString().replace("\n", "\n    ");
  }

	@Override
	public void validate() throws ValidationException {
		ValidatorFactory vf = ValidatorFactory.newInstance();

		ValidatoreIdentificativi validatoreId = ValidatoreIdentificativi.newInstance();

		validatoreId.validaIdDominio("idDominio", this.idDominio);
		validatoreId.validaIdUO("idUnitaOperativa", this.idUnitaOperativa, false);
		validatoreId.validaIdTipoVersamento("idTipoPendenza", this.idTipoPendenza, false);

		ValidatoreUtils.validaCausale(vf, "causale", causale);

		// Il vincolo di obbligatorieta' del soggetto pagatore e' stato eliminato per consentire di acquisire pendenze senza indicare il debitore.
		vf.getValidator("soggettoPagatore", this.soggettoPagatore).validateFields();

		ValidatoreUtils.validaImporto(vf, "importo", importo);
		ValidatoreUtils.validaNumeroAvviso(vf, "numeroAvviso", numeroAvviso);
		ValidatoreUtils.validaNumeroAvviso(vf, "sendNav", sendNav);
		// il NAV notificato serve solo all'attualizzazione SEND, quindi ha senso solo se questa e' abilitata
		if(this.sendNav != null && !Boolean.TRUE.equals(this.sendAbilitato)) {
			throw new ValidationException("Il campo sendNav puo' essere indicato solo se sendAbilitato e' true.");
		}
		ValidatoreUtils.validaData(vf, "dataValidita", this.dataValidita);
		ValidatoreUtils.validaData(vf, "dataScadenza", this.dataScadenza);
		ValidatoreUtils.validaData(vf, "dataPubblicazione", this.dataPubblicazione);
		ValidatoreUtils.validaAnnoRiferimento(vf, "annoRiferimento", annoRiferimento);
		ValidatoreUtils.validaCartellaPagamento(vf, "cartellaPagamento", cartellaPagamento);
		ValidatoreUtils.validaTassonomia(vf, "tassonomia", tassonomia);

		// con SEND abilitato una voce puo' avere importo 0: riceve le spese di notifica, e il core ne controlla la posizione
		if(Boolean.TRUE.equals(this.sendAbilitato) && this.voci != null) {
			for (NuovaVocePendenza voce : this.voci) {
				if(voce != null)
					voce.setImportoZeroAmmesso(true);
			}
		}
		vf.getValidator("voci", this.voci).notNull().minItems(1).maxItems(5).validateObjects();

		validatoreId.validaIdDirezione("direzione",this.direzione, false);
		validatoreId.validaIdDivisione("divisione",this.divisione, false);

		vf.getValidator("documento", this.documento).validateFields();

		ValidatoreUtils.validaData(vf, "dataNotificaAvviso", this.dataNotificaAvviso);
		ValidatoreUtils.validaData(vf, "dataPromemoriaScadenza", this.dataPromemoriaScadenza);

		vf.getValidator("proprieta", this.proprieta).validateFields();

		vf.getValidator("allegati", this.allegati).validateObjects();
	}
}



