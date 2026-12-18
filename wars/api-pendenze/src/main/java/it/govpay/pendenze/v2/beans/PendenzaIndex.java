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
import java.util.Date;
import java.util.List;
import java.util.Objects;

import com.fasterxml.jackson.annotation.JsonProperty;

import it.govpay.core.beans.JSONSerializable;
@com.fasterxml.jackson.annotation.JsonPropertyOrder({
"idA2A",
"idPendenza",
"idTipoPendenza",
"dominio",
"unitaOperativa",
"stato",
"descrizioneStato",
"segnalazioni",
"iuvAvviso",
"iuvPagamento",
"dataPagamento",
"causale",
"soggettoPagatore",
"importo",
"numeroAvviso",
"dataCaricamento",
"dataValidita",
"dataScadenza",
"dataPubblicazione",
"annoRiferimento",
"cartellaPagamento",
"datiAllegati",
"tassonomia",
"tassonomiaAvviso",
"direzione",
"divisione",
"documento",
"tipo",
"UUID",
"proprieta",
"sendAbilitato",
"sendNav",
"rpp",
"pagamenti",
})
public class PendenzaIndex extends JSONSerializable {

  @JsonProperty("idA2A")
  private String idA2A = null;

  @JsonProperty("idPendenza")
  private String idPendenza = null;

  @JsonProperty("idTipoPendenza")
  private String idTipoPendenza = null;

  @JsonProperty("dominio")
  private Dominio dominio = null;

  @JsonProperty("unitaOperativa")
  private UnitaOperativa unitaOperativa = null;

  @JsonProperty("stato")
  private StatoPendenza stato = null;

  @JsonProperty("descrizioneStato")
  private String descrizioneStato = null;

  @JsonProperty("segnalazioni")
  private List<Segnalazione> segnalazioni = null;

  @JsonProperty("iuvAvviso")
  private String iuvAvviso = null;

  @JsonProperty("iuvPagamento")
  private String iuvPagamento = null;

  @JsonProperty("dataPagamento")
  private Date dataPagamento = null;

  @JsonProperty("causale")
  private String causale = null;

  @JsonProperty("soggettoPagatore")
  private Soggetto soggettoPagatore = null;

  @JsonProperty("importo")
  private BigDecimal importo = null;

  @JsonProperty("numeroAvviso")
  private String numeroAvviso = null;

  @JsonProperty("dataCaricamento")
  private Date dataCaricamento = null;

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

  @JsonProperty("tassonomia")
  private String tassonomia = null;

  @JsonProperty("tassonomiaAvviso")
  private TassonomiaAvviso tassonomiaAvviso = null;

  @JsonProperty("direzione")
  private String direzione = null;

  @JsonProperty("divisione")
  private String divisione = null;

  @JsonProperty("documento")
  private Documento documento = null;

  @JsonProperty("tipo")
  private TipoPendenzaTipologia tipo = null;

  @JsonProperty("UUID")
  private String UUID = null;

  @JsonProperty("proprieta")
  private ProprietaPendenza proprieta = null;

  @JsonProperty("sendAbilitato")
  private Boolean sendAbilitato = Boolean.FALSE;

  @JsonProperty("sendNav")
  private String sendNav = null;

  @JsonProperty("rpp")
  private String rpp = null;

  @JsonProperty("pagamenti")
  private String pagamenti = null;

  /**
   * Identificativo del gestionale responsabile della pendenza
   **/
  public PendenzaIndex idA2A(String idA2A) {
    this.idA2A = idA2A;
    return this;
  }

  @JsonProperty("idA2A")
  public String getIdA2A() {
    return idA2A;
  }
  public void setIdA2A(String idA2A) {
    this.idA2A = idA2A;
  }

  /**
   * Identificativo della pendenza nel gestionale responsabile
   **/
  public PendenzaIndex idPendenza(String idPendenza) {
    this.idPendenza = idPendenza;
    return this;
  }

  @JsonProperty("idPendenza")
  public String getIdPendenza() {
    return idPendenza;
  }
  public void setIdPendenza(String idPendenza) {
    this.idPendenza = idPendenza;
  }

  /**
   * Identificativo della tipologia pendenza
   **/
  public PendenzaIndex idTipoPendenza(String idTipoPendenza) {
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
   **/
  public PendenzaIndex dominio(Dominio dominio) {
    this.dominio = dominio;
    return this;
  }

  @JsonProperty("dominio")
  public Dominio getDominio() {
    return dominio;
  }
  public void setDominio(Dominio dominio) {
    this.dominio = dominio;
  }

  /**
   **/
  public PendenzaIndex unitaOperativa(UnitaOperativa unitaOperativa) {
    this.unitaOperativa = unitaOperativa;
    return this;
  }

  @JsonProperty("unitaOperativa")
  public UnitaOperativa getUnitaOperativa() {
    return unitaOperativa;
  }
  public void setUnitaOperativa(UnitaOperativa unitaOperativa) {
    this.unitaOperativa = unitaOperativa;
  }

  /**
   **/
  public PendenzaIndex stato(StatoPendenza stato) {
    this.stato = stato;
    return this;
  }

  @JsonProperty("stato")
  public StatoPendenza getStato() {
    return stato;
  }
  public void setStato(StatoPendenza stato) {
    this.stato = stato;
  }

  /**
   * Descrizione estesa dello stato di elaborazione della pendenza
   **/
  public PendenzaIndex descrizioneStato(String descrizioneStato) {
    this.descrizioneStato = descrizioneStato;
    return this;
  }

  @JsonProperty("descrizioneStato")
  public String getDescrizioneStato() {
    return descrizioneStato;
  }
  public void setDescrizioneStato(String descrizioneStato) {
    this.descrizioneStato = descrizioneStato;
  }

  /**
   **/
  public PendenzaIndex segnalazioni(List<Segnalazione> segnalazioni) {
    this.segnalazioni = segnalazioni;
    return this;
  }

  @JsonProperty("segnalazioni")
  public List<Segnalazione> getSegnalazioni() {
    return segnalazioni;
  }
  public void setSegnalazioni(List<Segnalazione> segnalazioni) {
    this.segnalazioni = segnalazioni;
  }

  /**
   * Iuv avviso, assegnato se pagabile da psp
   **/
  public PendenzaIndex iuvAvviso(String iuvAvviso) {
    this.iuvAvviso = iuvAvviso;
    return this;
  }

  @JsonProperty("iuvAvviso")
  public String getIuvAvviso() {
    return iuvAvviso;
  }
  public void setIuvAvviso(String iuvAvviso) {
    this.iuvAvviso = iuvAvviso;
  }

  /**
   * Iuv dell'ultimo pagamento eseguito con successo
   **/
  public PendenzaIndex iuvPagamento(String iuvPagamento) {
    this.iuvPagamento = iuvPagamento;
    return this;
  }

  @JsonProperty("iuvPagamento")
  public String getIuvPagamento() {
    return iuvPagamento;
  }
  public void setIuvPagamento(String iuvPagamento) {
    this.iuvPagamento = iuvPagamento;
  }

  /**
   * Data di pagamento della pendenza
   **/
  public PendenzaIndex dataPagamento(Date dataPagamento) {
    this.dataPagamento = dataPagamento;
    return this;
  }

  @JsonProperty("dataPagamento")
  public Date getDataPagamento() {
    return dataPagamento;
  }
  public void setDataPagamento(Date dataPagamento) {
    this.dataPagamento = dataPagamento;
  }

  /**
   * Descrizione da inserire nell'avviso di pagamento
   **/
  public PendenzaIndex causale(String causale) {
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
  public PendenzaIndex soggettoPagatore(Soggetto soggettoPagatore) {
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
  public PendenzaIndex importo(BigDecimal importo) {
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
  public PendenzaIndex numeroAvviso(String numeroAvviso) {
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
   * Data di emissione della pendenza
   **/
  public PendenzaIndex dataCaricamento(Date dataCaricamento) {
    this.dataCaricamento = dataCaricamento;
    return this;
  }

  @JsonProperty("dataCaricamento")
  public Date getDataCaricamento() {
    return dataCaricamento;
  }
  public void setDataCaricamento(Date dataCaricamento) {
    this.dataCaricamento = dataCaricamento;
  }

  /**
   * Data di validita dei dati della pendenza, decorsa la quale la pendenza può subire variazioni.
   **/
  public PendenzaIndex dataValidita(Date dataValidita) {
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
  public PendenzaIndex dataScadenza(Date dataScadenza) {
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
  public PendenzaIndex dataPubblicazione(Date dataPubblicazione) {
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
  public PendenzaIndex annoRiferimento(BigDecimal annoRiferimento) {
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
  public PendenzaIndex cartellaPagamento(String cartellaPagamento) {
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
  public PendenzaIndex datiAllegati(Object datiAllegati) {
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
   * Macro categoria della pendenza secondo la classificazione del creditore
   **/
  public PendenzaIndex tassonomia(String tassonomia) {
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
  public PendenzaIndex tassonomiaAvviso(TassonomiaAvviso tassonomiaAvviso) {
    this.tassonomiaAvviso = tassonomiaAvviso;
    return this;
  }

  @JsonProperty("tassonomiaAvviso")
  public TassonomiaAvviso getTassonomiaAvviso() {
    return tassonomiaAvviso;
  }
  public void setTassonomiaAvviso(TassonomiaAvviso tassonomiaAvviso) {
    this.tassonomiaAvviso = tassonomiaAvviso;
  }

  /**
   * Identificativo della direzione interna all'ente creditore
   **/
  public PendenzaIndex direzione(String direzione) {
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
  public PendenzaIndex divisione(String divisione) {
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
   **/
  public PendenzaIndex documento(Documento documento) {
    this.documento = documento;
    return this;
  }

  @JsonProperty("documento")
  public Documento getDocumento() {
    return documento;
  }
  public void setDocumento(Documento documento) {
    this.documento = documento;
  }

  /**
   **/
  public PendenzaIndex tipo(TipoPendenzaTipologia tipo) {
    this.tipo = tipo;
    return this;
  }

  @JsonProperty("tipo")
  public TipoPendenzaTipologia getTipo() {
    return tipo;
  }
  public void setTipo(TipoPendenzaTipologia tipo) {
    this.tipo = tipo;
  }

  /**
   * Parametro di randomizzazione delle URL di pagamento statiche
   **/
  public PendenzaIndex UUID(String UUID) {
    this.UUID = UUID;
    return this;
  }

  @JsonProperty("UUID")
  public String getUUID() {
    return UUID;
  }
  public void setUUID(String UUID) {
    this.UUID = UUID;
  }

  /**
   **/
  public PendenzaIndex proprieta(ProprietaPendenza proprieta) {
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
  public PendenzaIndex sendAbilitato(Boolean sendAbilitato) {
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
  public PendenzaIndex sendNav(String sendNav) {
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
   * Url per l'elenco delle rpp emesse per la pendenza
   **/
  public PendenzaIndex rpp(String rpp) {
    this.rpp = rpp;
    return this;
  }

  @JsonProperty("rpp")
  public String getRpp() {
    return rpp;
  }
  public void setRpp(String rpp) {
    this.rpp = rpp;
  }

  /**
   * Url per l'elenco dei pagamenti da portale comprensivi della pendenza
   **/
  public PendenzaIndex pagamenti(String pagamenti) {
    this.pagamenti = pagamenti;
    return this;
  }

  @JsonProperty("pagamenti")
  public String getPagamenti() {
    return pagamenti;
  }
  public void setPagamenti(String pagamenti) {
    this.pagamenti = pagamenti;
  }

  @Override
  public boolean equals(java.lang.Object o) {
    if (this == o) {
      return true;
    }
    if (o == null || getClass() != o.getClass()) {
      return false;
    }
    PendenzaIndex pendenzaIndex = (PendenzaIndex) o;
    return Objects.equals(idA2A, pendenzaIndex.idA2A) &&
        Objects.equals(idPendenza, pendenzaIndex.idPendenza) &&
        Objects.equals(idTipoPendenza, pendenzaIndex.idTipoPendenza) &&
        Objects.equals(dominio, pendenzaIndex.dominio) &&
        Objects.equals(unitaOperativa, pendenzaIndex.unitaOperativa) &&
        Objects.equals(stato, pendenzaIndex.stato) &&
        Objects.equals(descrizioneStato, pendenzaIndex.descrizioneStato) &&
        Objects.equals(segnalazioni, pendenzaIndex.segnalazioni) &&
        Objects.equals(iuvAvviso, pendenzaIndex.iuvAvviso) &&
        Objects.equals(iuvPagamento, pendenzaIndex.iuvPagamento) &&
        Objects.equals(dataPagamento, pendenzaIndex.dataPagamento) &&
        Objects.equals(causale, pendenzaIndex.causale) &&
        Objects.equals(soggettoPagatore, pendenzaIndex.soggettoPagatore) &&
        Objects.equals(importo, pendenzaIndex.importo) &&
        Objects.equals(numeroAvviso, pendenzaIndex.numeroAvviso) &&
        Objects.equals(dataCaricamento, pendenzaIndex.dataCaricamento) &&
        Objects.equals(dataValidita, pendenzaIndex.dataValidita) &&
        Objects.equals(dataScadenza, pendenzaIndex.dataScadenza) &&
        Objects.equals(dataPubblicazione, pendenzaIndex.dataPubblicazione) &&
        Objects.equals(annoRiferimento, pendenzaIndex.annoRiferimento) &&
        Objects.equals(cartellaPagamento, pendenzaIndex.cartellaPagamento) &&
        Objects.equals(datiAllegati, pendenzaIndex.datiAllegati) &&
        Objects.equals(tassonomia, pendenzaIndex.tassonomia) &&
        Objects.equals(tassonomiaAvviso, pendenzaIndex.tassonomiaAvviso) &&
        Objects.equals(direzione, pendenzaIndex.direzione) &&
        Objects.equals(divisione, pendenzaIndex.divisione) &&
        Objects.equals(documento, pendenzaIndex.documento) &&
        Objects.equals(tipo, pendenzaIndex.tipo) &&
        Objects.equals(UUID, pendenzaIndex.UUID) &&
        Objects.equals(proprieta, pendenzaIndex.proprieta) &&
        Objects.equals(sendAbilitato, pendenzaIndex.sendAbilitato) &&
        Objects.equals(sendNav, pendenzaIndex.sendNav) &&
        Objects.equals(rpp, pendenzaIndex.rpp) &&
        Objects.equals(pagamenti, pendenzaIndex.pagamenti);
  }

  @Override
  public int hashCode() {
    return Objects.hash(idA2A, idPendenza, idTipoPendenza, dominio, unitaOperativa, stato, descrizioneStato, segnalazioni, iuvAvviso, iuvPagamento, dataPagamento, causale, soggettoPagatore, importo, numeroAvviso, dataCaricamento, dataValidita, dataScadenza, dataPubblicazione, annoRiferimento, cartellaPagamento, datiAllegati, tassonomia, tassonomiaAvviso, direzione, divisione, documento, tipo, UUID, proprieta, sendAbilitato, sendNav, rpp, pagamenti);
  }

  public static PendenzaIndex parse(String json) throws it.govpay.core.exceptions.IOException {
    return parse(json, PendenzaIndex.class);
  }

  @Override
  public String getJsonIdFilter() {
    return "pendenzaIndex";
  }

  @Override
  public String toString() {
    StringBuilder sb = new StringBuilder();
    sb.append("class PendenzaIndex {\n");
    sb.append("    ").append(toIndentedString(super.toString())).append('\n');
    sb.append("    idA2A: ").append(toIndentedString(idA2A)).append('\n');
    sb.append("    idPendenza: ").append(toIndentedString(idPendenza)).append('\n');
    sb.append("    idTipoPendenza: ").append(toIndentedString(idTipoPendenza)).append('\n');
    sb.append("    dominio: ").append(toIndentedString(dominio)).append('\n');
    sb.append("    unitaOperativa: ").append(toIndentedString(unitaOperativa)).append('\n');
    sb.append("    stato: ").append(toIndentedString(stato)).append('\n');
    sb.append("    descrizioneStato: ").append(toIndentedString(descrizioneStato)).append('\n');
    sb.append("    segnalazioni: ").append(toIndentedString(segnalazioni)).append('\n');
    sb.append("    iuvAvviso: ").append(toIndentedString(iuvAvviso)).append('\n');
    sb.append("    iuvPagamento: ").append(toIndentedString(iuvPagamento)).append('\n');
    sb.append("    dataPagamento: ").append(toIndentedString(dataPagamento)).append('\n');
    sb.append("    causale: ").append(toIndentedString(causale)).append('\n');
    sb.append("    soggettoPagatore: ").append(toIndentedString(soggettoPagatore)).append('\n');
    sb.append("    importo: ").append(toIndentedString(importo)).append('\n');
    sb.append("    numeroAvviso: ").append(toIndentedString(numeroAvviso)).append('\n');
    sb.append("    dataCaricamento: ").append(toIndentedString(dataCaricamento)).append('\n');
    sb.append("    dataValidita: ").append(toIndentedString(dataValidita)).append('\n');
    sb.append("    dataScadenza: ").append(toIndentedString(dataScadenza)).append('\n');
    sb.append("    dataPubblicazione: ").append(toIndentedString(dataPubblicazione)).append('\n');
    sb.append("    annoRiferimento: ").append(toIndentedString(annoRiferimento)).append('\n');
    sb.append("    cartellaPagamento: ").append(toIndentedString(cartellaPagamento)).append('\n');
    sb.append("    datiAllegati: ").append(toIndentedString(datiAllegati)).append('\n');
    sb.append("    tassonomia: ").append(toIndentedString(tassonomia)).append('\n');
    sb.append("    tassonomiaAvviso: ").append(toIndentedString(tassonomiaAvviso)).append('\n');
    sb.append("    direzione: ").append(toIndentedString(direzione)).append('\n');
    sb.append("    divisione: ").append(toIndentedString(divisione)).append('\n');
    sb.append("    documento: ").append(toIndentedString(documento)).append('\n');
    sb.append("    tipo: ").append(toIndentedString(tipo)).append('\n');
    sb.append("    UUID: ").append(toIndentedString(UUID)).append('\n');
    sb.append("    proprieta: ").append(toIndentedString(proprieta)).append('\n');
    sb.append("    sendAbilitato: ").append(toIndentedString(sendAbilitato)).append('\n');
    sb.append("    sendNav: ").append(toIndentedString(sendNav)).append('\n');
    sb.append("    rpp: ").append(toIndentedString(rpp)).append('\n');
    sb.append("    pagamenti: ").append(toIndentedString(pagamenti)).append('\n');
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
}



