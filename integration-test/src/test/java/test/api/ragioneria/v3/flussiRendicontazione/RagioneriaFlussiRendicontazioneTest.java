package test.api.ragioneria.v3.flussiRendicontazione;

import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;

import com.intuit.karate.core.MockServer;
import com.intuit.karate.junit5.Karate;

public class RagioneriaFlussiRendicontazioneTest {
	
	private static MockServer mockservice;
	
    @BeforeAll
    public static void beforeAll() {
        mockservice = MockServer.feature("classpath:utils/mock-ente.feature").http(8888).build();
    }
    
    @AfterAll
    public static void afterAll() {
    	mockservice.stop();
    }

    // Esegue le feature del package del runner e delle sue sottocartelle, come il runner JUnit 4 di Karate 0.9
    @Karate.Test
    public Karate test() {
        return Karate.run().relativeTo(getClass());
    }
}