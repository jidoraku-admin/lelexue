package jidoraku.lelexue.aigateway;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.time.Clock;
import java.util.HashMap;
import java.util.Map;
import org.junit.jupiter.api.Test;

class GatewayMainTest {
    private static Map<String, String> env() {
        Map<String, String> m = new HashMap<>();
        m.put("AI_GATEWAY_BIND_HOST", "127.0.0.1");
        m.put("AI_GATEWAY_PORT", "0");
        m.put("AI_GATEWAY_TOKENS", "english:tok-en, math:tok-ma");
        m.put("CF_ACCOUNT_ID", "acc");
        m.put("CF_API_TOKEN", "cf");
        m.put("AI_GATEWAY_TEXT_MODEL", "m");
        return m;
    }

    @Test
    void buildsAndBindsToGivenAddress() throws Exception {
        var s = GatewayMain.build(env(), Clock.systemUTC());
        s.start();
        try {
            assertTrue(s.port() > 0);
        } finally {
            s.stop();
        }
    }

    @Test
    void rejectsWildcardBind() {
        var e = env();
        e.put("AI_GATEWAY_BIND_HOST", "0.0.0.0");
        assertThrows(IllegalArgumentException.class, () -> GatewayMain.build(e, Clock.systemUTC()));
    }

    @Test
    void missingBindHostOrTokensFails() {
        var a = env();
        a.remove("AI_GATEWAY_BIND_HOST");
        assertThrows(IllegalArgumentException.class, () -> GatewayMain.build(a, Clock.systemUTC()));
        var b = env();
        b.remove("AI_GATEWAY_TOKENS");
        assertThrows(IllegalArgumentException.class, () -> GatewayMain.build(b, Clock.systemUTC()));
    }

    @Test
    void parseTokensRejectsMalformedWithoutEchoingToken() {
        var ex = assertThrows(IllegalArgumentException.class, () -> GatewayMain.parseTokens("english-secret"));
        assertTrue(!ex.getMessage().contains("secret"));
        assertEquals(2, GatewayMain.parseTokens("a:b,c:d").size());
    }
}
