package test.api.pendenza.v3;

import com.intuit.karate.junit5.Karate;

/**
 * API Pendenze v3 di govpay-pendenze-api: posizioni debitorie, opzioni di
 * pagamento, debitori e pendenze.
 *
 * Esegue le feature del package e delle sue sottocartelle. Gli scenari con il
 * tag @bug documentano un difetto aperto di un componente, indicato dal tag
 * @componente-numeroissue (es. @pendenze-api-58): restano esclusi finche' la
 * issue non e' chiusa. Per eseguirli: -Dkarate.options="--tags @bug".
 *
 * La v3 non chiama il connettore dell'ente, quindi il runner non avvia il mock
 * dell'ente.
 */
public class PendenzaV3Test {

    @Karate.Test
    public Karate test() {
        return Karate.run().relativeTo(getClass()).tags("~@bug");
    }
}
