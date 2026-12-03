package jidoraku.lelexue.identity;

import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import org.springframework.jdbc.datasource.DriverManagerDataSource;

import java.time.Duration;
import java.time.Instant;
import java.util.concurrent.atomic.AtomicReference;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

/** 家长账号加口令登录、失败锁定与改口令（identity.md §9，依据 0019、0020）。 */
class CredentialLoginTest {

    private static final String PASSWORD = "correct-horse-1";

    private DriverManagerDataSource ds;
    private AtomicReference<Instant> clock;
    private IdentityService svc;

    @BeforeEach
    void setUp() {
        ds = new DriverManagerDataSource(
                System.getenv().getOrDefault("IDENTITY_TEST_DB_URL",
                        "jdbc:mysql://localhost:3306/identity_test?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC"),
                System.getenv().getOrDefault("IDENTITY_TEST_DB_USER", "identity_test"),
                System.getenv().getOrDefault("IDENTITY_TEST_DB_PASSWORD", "identity_test"));
        Flyway flyway = Flyway.configure().dataSource(ds).locations("classpath:db/migration").cleanDisabled(false).load();
        flyway.clean();
        flyway.migrate();
        clock = new AtomicReference<>(Instant.parse("2026-12-03T00:00:00Z"));
        svc = new IdentityService(ds, 3, new PasswordHasher(1_000, new java.security.SecureRandom()),
                new LoginLockout(clock::get));
        svc.registerParent("cp1", null);
        svc.setParentCredential("cp1", "parentone", PASSWORD);
    }

    private void assertCode(String code, Runnable action) {
        CredentialException e = assertThrows(CredentialException.class, action::run);
        assertEquals(code, e.getCode());
    }

    @Test
    void enrolledParentCanLogIn() {
        IdentityService.LoginResult r = svc.login("parentone", PASSWORD);
        assertEquals("cp1", r.userId());
        assertEquals(AccountKind.PARENT, r.kind());
    }

    @Test
    void loginNameIsCaseInsensitive() {
        assertEquals("cp1", svc.login("ParentOne", PASSWORD).userId());
    }

    @Test
    void wrongPasswordAndUnknownNameReturnTheSameCode() {
        assertCode(CredentialException.INVALID_CREDENTIALS, () -> svc.login("parentone", "wrong-password-9"));
        assertCode(CredentialException.INVALID_CREDENTIALS, () -> svc.login("nobodyhere1", PASSWORD));
    }

    @Test
    void fiveFailuresLockEvenTheCorrectPasswordUntilFifteenMinutesPass() {
        for (int i = 0; i < 5; i++) {
            assertCode(CredentialException.INVALID_CREDENTIALS, () -> svc.login("parentone", "wrong-password-9"));
        }
        assertCode(CredentialException.LOCKED, () -> svc.login("parentone", PASSWORD));
        clock.set(clock.get().plus(Duration.ofMinutes(14)));
        assertCode(CredentialException.LOCKED, () -> svc.login("parentone", PASSWORD));
        clock.set(clock.get().plus(Duration.ofMinutes(2)));
        assertEquals("cp1", svc.login("parentone", PASSWORD).userId());
    }

    @Test
    void failuresCountForUnknownNamesToo() {
        for (int i = 0; i < 5; i++) {
            assertCode(CredentialException.INVALID_CREDENTIALS, () -> svc.login("ghostname1", PASSWORD));
        }
        assertCode(CredentialException.LOCKED, () -> svc.login("ghostname1", PASSWORD));
    }

    @Test
    void successfulLoginClearsFailureCount() {
        for (int i = 0; i < 4; i++) {
            assertCode(CredentialException.INVALID_CREDENTIALS, () -> svc.login("parentone", "wrong-password-9"));
        }
        svc.login("parentone", PASSWORD);
        for (int i = 0; i < 4; i++) {
            assertCode(CredentialException.INVALID_CREDENTIALS, () -> svc.login("parentone", "wrong-password-9"));
        }
        assertEquals("cp1", svc.login("parentone", PASSWORD).userId());
    }

    @Test
    void credentialCanBeSetOnlyOnce() {
        assertThrows(IdentityException.class, () -> svc.setParentCredential("cp1", "parenttwo", PASSWORD));
    }

    @Test
    void loginNameMustBeUniqueAcrossAccounts() {
        svc.registerParent("cp2", null);
        assertThrows(IdentityException.class, () -> svc.setParentCredential("cp2", "parentone", PASSWORD));
    }

    @Test
    void enrolmentRejectsBadLoginNameAndPassword() {
        svc.registerParent("cp3", null);
        assertThrows(IdentityException.class, () -> svc.setParentCredential("cp3", "123456", PASSWORD));
        assertThrows(IdentityException.class, () -> svc.setParentCredential("cp3", "parentthree", "short"));
        assertThrows(IdentityException.class, () -> svc.setParentCredential("cp3", "parentthree", "parentthree"));
    }

    @Test
    void enrolmentRejectsStudentAccounts() {
        svc.createStudent("cp1", "st1", "stuone");
        assertThrows(IdentityException.class, () -> svc.setParentCredential("st1", "studentcred", PASSWORD));
    }

    @Test
    void changePasswordReplacesOldPassword() {
        svc.changePassword("cp1", PASSWORD, "new-password-2");
        assertCode(CredentialException.INVALID_CREDENTIALS, () -> svc.login("parentone", PASSWORD));
        assertEquals("cp1", svc.login("parentone", "new-password-2").userId());
    }

    @Test
    void changePasswordNeedsOldPasswordAndCountsTowardLockout() {
        for (int i = 0; i < 5; i++) {
            assertCode(CredentialException.INVALID_CREDENTIALS,
                    () -> svc.changePassword("cp1", "wrong-password-9", "new-password-2"));
        }
        assertCode(CredentialException.LOCKED, () -> svc.changePassword("cp1", PASSWORD, "new-password-2"));
        assertCode(CredentialException.LOCKED, () -> svc.login("parentone", PASSWORD));
    }

    @Test
    void changePasswordRejectsNewPasswordEqualToLoginName() {
        assertThrows(IdentityException.class, () -> svc.changePassword("cp1", PASSWORD, "parentone"));
        assertEquals("cp1", svc.login("parentone", PASSWORD).userId());
    }
}
