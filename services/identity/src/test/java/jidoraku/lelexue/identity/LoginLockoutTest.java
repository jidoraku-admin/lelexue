package jidoraku.lelexue.identity;

import org.junit.jupiter.api.Test;

import java.time.Duration;
import java.time.Instant;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class LoginLockoutTest {

    private Instant now = Instant.parse("2026-12-03T00:00:00Z");
    private final LoginLockout lockout = new LoginLockout(() -> now);

    @Test
    void fiveFailuresLockForFifteenMinutes() {
        for (int i = 0; i < 4; i++) {
            lockout.recordFailure("parent01");
        }
        assertFalse(lockout.isLocked("parent01"));
        lockout.recordFailure("parent01");
        assertTrue(lockout.isLocked("parent01"));

        now = now.plus(Duration.ofMinutes(14).plusSeconds(59));
        assertTrue(lockout.isLocked("parent01"));
        now = now.plusSeconds(1);
        assertFalse(lockout.isLocked("parent01"));
    }

    @Test
    void successClearsFailureCount() {
        for (int i = 0; i < 4; i++) {
            lockout.recordFailure("parent01");
        }
        lockout.recordSuccess("parent01");
        for (int i = 0; i < 4; i++) {
            lockout.recordFailure("parent01");
        }
        assertFalse(lockout.isLocked("parent01"));
    }

    @Test
    void keysAreIndependentAndCaseInsensitive() {
        for (int i = 0; i < 5; i++) {
            lockout.recordFailure("Parent01");
        }
        assertTrue(lockout.isLocked("parent01"));
        assertFalse(lockout.isLocked("kid0001"));
    }
}
