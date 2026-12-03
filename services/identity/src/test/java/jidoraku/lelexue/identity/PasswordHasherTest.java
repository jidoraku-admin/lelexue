package jidoraku.lelexue.identity;

import org.junit.jupiter.api.Test;

import java.security.SecureRandom;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

class PasswordHasherTest {

    private final PasswordHasher hasher = new PasswordHasher(1_000, new SecureRandom());

    @Test
    void verifiesCorrectPasswordOnly() {
        String stored = hasher.hash("correct-horse");
        assertTrue(hasher.verify("correct-horse", stored));
        assertFalse(hasher.verify("correct-horsf", stored));
        assertFalse(hasher.verify("", stored));
    }

    @Test
    void saltMakesEachHashDifferent() {
        String a = hasher.hash("same-password");
        String b = hasher.hash("same-password");
        assertNotEquals(a, b);
        assertTrue(hasher.verify("same-password", a));
        assertTrue(hasher.verify("same-password", b));
    }

    @Test
    void storesAlgorithmAndIterations() {
        String stored = hasher.hash("password12");
        String[] parts = stored.split("\\$");
        assertEquals(4, parts.length);
        assertEquals("pbkdf2_sha256", parts[0]);
        assertEquals("1000", parts[1]);
        assertFalse(stored.contains("password12"));
    }

    @Test
    void malformedOrForeignStoredValuesFailClosed() {
        assertFalse(hasher.verify("password12", null));
        assertFalse(hasher.verify("password12", "plain-text"));
        assertFalse(hasher.verify("password12", "md5$1$AAAA$AAAA"));
        assertFalse(hasher.verify("password12", "pbkdf2_sha256$0$AAAA$AAAA"));
        assertFalse(hasher.verify("password12", "pbkdf2_sha256$x$AAAA$AAAA"));
        assertFalse(hasher.verify("password12", "pbkdf2_sha256$1000$!!!$!!!"));
    }

    @Test
    void rejectsNonPositiveIterations() {
        org.junit.jupiter.api.Assertions.assertThrows(IllegalArgumentException.class,
                () -> new PasswordHasher(0, new SecureRandom()));
    }
}
