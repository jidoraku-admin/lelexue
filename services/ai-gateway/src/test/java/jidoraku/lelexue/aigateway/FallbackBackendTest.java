package jidoraku.lelexue.aigateway;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.Test;

class FallbackBackendTest {
    private static final GatewayRequest REQ =
        new GatewayRequest("english", Purpose.ITEM_GEN, null, List.of("stem"), List.of("x"), Map.of());

    private static ModelBackend ok(String text) {
        return new ModelBackend() {
            @Override
            public String complete(GatewayRequest r) { return text; }

            @Override
            public List<List<Double>> embed(GatewayRequest r) { return List.of(List.of(1.0)); }
        };
    }

    /** complete 与 embed 都不可用。 */
    private static ModelBackend down(String reason) {
        return r -> { throw new ModelBackend.BackendUnavailableException(reason); };
    }

    @Test
    void usesPrimaryWhenAvailable() throws Exception {
        List<String> log = new ArrayList<>();
        assertEquals("a", new FallbackBackend(ok("a"), ok("b"), log::add).complete(REQ));
        assertTrue(log.isEmpty());
    }

    @Test
    void switchesToBackupAndReportsReason() throws Exception {
        List<String> log = new ArrayList<>();
        assertEquals("b", new FallbackBackend(down("cloudflare status 429"), ok("b"), log::add).complete(REQ));
        assertEquals(List.of("cloudflare status 429"), log);
    }

    @Test
    void bothDownIsUnavailable() {
        assertThrows(ModelBackend.BackendUnavailableException.class,
            () -> new FallbackBackend(down("p"), down("b"), r -> { }).complete(REQ));
    }

    @Test
    void embedNeverMixesProviders() {
        assertThrows(ModelBackend.BackendUnavailableException.class,
            () -> new FallbackBackend(down("p"), ok("b"), r -> { }).embed(REQ));
    }
}
