package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.Test;

class DataPlatformConfigTest {
    private static Map<String, String> base() {
        Map<String, String> m = new HashMap<>();
        m.put("DATA_PLATFORM_DB_URL", "jdbc:mysql://h/db");
        m.put("DATA_PLATFORM_DB_USER", "u");
        m.put("DATA_PLATFORM_DB_PASSWORD", "secret");
        return m;
    }

    @Test
    void defaultsAreLocalAndSafe() {
        DataPlatformConfig c = DataPlatformConfig.fromEnv(base());
        assertEquals("127.0.0.1", c.bindHost());
        assertEquals(8082, c.port());
        assertFalse(c.referralEnabled());
        assertEquals("", c.identityDbUrl());
    }

    @Test
    void readsOverrides() {
        Map<String, String> m = base();
        m.put("DATA_PLATFORM_PORT", " 9000 ");
        m.put("DATA_PLATFORM_REFERRAL_ENABLED", "true");
        m.put("DATA_PLATFORM_IDENTITY_DB_URL", "jdbc:mysql://h/identity");
        DataPlatformConfig c = DataPlatformConfig.fromEnv(m);
        assertEquals(9000, c.port());
        assertTrue(c.referralEnabled());
        assertEquals("jdbc:mysql://h/identity", c.identityDbUrl());
    }

    @Test
    void missingRequiredFails() {
        for (String k : List.of("DATA_PLATFORM_DB_URL", "DATA_PLATFORM_DB_USER", "DATA_PLATFORM_DB_PASSWORD")) {
            Map<String, String> m = base();
            m.remove(k);
            assertTrue(assertThrows(IllegalArgumentException.class, () -> DataPlatformConfig.fromEnv(m))
                    .getMessage().contains(k));
        }
    }

    @Test
    void badPortFails() {
        Map<String, String> m = base();
        m.put("DATA_PLATFORM_PORT", "abc");
        assertThrows(IllegalArgumentException.class, () -> DataPlatformConfig.fromEnv(m));
        m.put("DATA_PLATFORM_PORT", "70000");
        assertThrows(IllegalArgumentException.class, () -> DataPlatformConfig.fromEnv(m));
    }

    @Test
    void toStringHidesSecrets() {
        assertFalse(DataPlatformConfig.fromEnv(base()).toString().contains("secret"));
    }
}
