-- GovPay - TESTSUITE DI INTEGRAZIONE - utenza applicativa dei componenti
--
-- Utenza 'gpBatch' (password di test 'Password1!'), associata all'applicazione
-- omonima: e' un'utenza APPLICATIVA, l'unico tipo che govpay-pafornode-api
-- accetta sul canale interno /internal/PagamentiTelematiciCCPservice.
-- La usano, con le credenziali del docker-compose.yml:
--   - govpay-rt-batch     (GOVPAY_AUTH_USERNAME / GOVPAY_AUTH_PASSWORD)
--   - govpay-console-api  (PAFORNODE_AUTH_USERNAME / PAFORNODE_AUTH_PASSWORD)
-- per inviare a pafornode-api le ricevute recuperate o caricate a mano.
--
-- Applicata da src/main/resources/scripts/jenkins.install.sh dopo lo schema
-- del core e lo SQL dei componenti. Solo per la testsuite: in produzione
-- utenza e password si definiscono dalla console.

INSERT INTO utenze (principal, principal_originale, abilitato, autorizzazione_domini_star, autorizzazione_tipi_vers_star, password)
  VALUES ('gpBatch', 'gpBatch', TRUE, TRUE, TRUE,
    '$6$CpO1fOl0A7OIgXYj$qf6QnI1LA9o/nQXDYy9Qv2XU.4VxV221nt7NNsU/AWEU6iER5ZiKgWhVWEb.o4iZwfRluZo1iPG2z0pLDRTCr/');

INSERT INTO applicazioni (cod_applicazione, id_utenza, auto_iuv, firma_ricevuta, trusted)
  VALUES ('gpBatch', (SELECT id FROM utenze WHERE principal = 'gpBatch'), FALSE, '0', FALSE);

INSERT INTO acl (ruolo, id_utenza, servizio, diritti)
  VALUES (NULL, (SELECT id FROM utenze WHERE principal = 'gpBatch'), 'Pagamenti', 'RW');
INSERT INTO acl (ruolo, id_utenza, servizio, diritti)
  VALUES (NULL, (SELECT id FROM utenze WHERE principal = 'gpBatch'), 'Pendenze', 'RW');
INSERT INTO acl (ruolo, id_utenza, servizio, diritti)
  VALUES (NULL, (SELECT id FROM utenze WHERE principal = 'gpBatch'), 'Rendicontazioni e Incassi', 'RW');
