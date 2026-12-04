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

/**
 * 学生字母登录名与家长设置的口令（identity.md §8，依据 0020、0028）。
 * 覆盖：登录名全局唯一、家长设置或重置口令、只能由所属母账号操作、口令规则（§8.1，6–32 位）、学生登录与锁定。
 */
class StudentCredentialTest {

    private static final String PARENT_PASSWORD = "parent-pass-1";
    private static final String STUDENT_PASSWORD = "stu-pass-1";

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
        svc.registerParent("sp1", null);
        svc.setParentCredential("sp1", "parentone", PARENT_PASSWORD);
        svc.registerParent("sp2", null);
        svc.setParentCredential("sp2", "parenttwo", PARENT_PASSWORD);
    }

    private void assertCode(String code, Runnable action) {
        CredentialException e = assertThrows(CredentialException.class, action::run);
        assertEquals(code, e.getCode());
    }

    private void assertRejected(Runnable action, String message) {
        IdentityException e = assertThrows(IdentityException.class, action::run);
        assertEquals(message, e.getMessage());
    }

    @Test
    void studentCreatedWithInitialPasswordCanLogIn() {
        svc.createStudent("sp1", "st1", "stuone", STUDENT_PASSWORD);
        IdentityService.LoginResult r = svc.login("stuone", STUDENT_PASSWORD);
        assertEquals("st1", r.userId());
        assertEquals(AccountKind.STUDENT, r.kind());
    }

    @Test
    void studentCreatedWithoutPasswordCannotLogInUntilParentSetsOne() {
        svc.createStudent("sp1", "st1", "stuone");
        assertCode(CredentialException.INVALID_CREDENTIALS, () -> svc.login("stuone", STUDENT_PASSWORD));

        svc.resetStudentPassword("sp1", "st1", STUDENT_PASSWORD);
        assertEquals("st1", svc.login("stuone", STUDENT_PASSWORD).userId());
    }

    @Test
    void parentResetReplacesTheOldPassword() {
        svc.createStudent("sp1", "st1", "stuone", STUDENT_PASSWORD);
        svc.resetStudentPassword("sp1", "st1", "new-stu-pass");
        assertCode(CredentialException.INVALID_CREDENTIALS, () -> svc.login("stuone", STUDENT_PASSWORD));
        assertEquals("st1", svc.login("stuone", "new-stu-pass").userId());
    }

    @Test
    void onlyTheOwningParentCanResetAStudentPassword() {
        svc.createStudent("sp1", "st1", "stuone", STUDENT_PASSWORD);
        assertRejected(() -> svc.resetStudentPassword("sp2", "st1", "other-pass-1"),
                "student does not belong to this parent");
        assertEquals("st1", svc.login("stuone", STUDENT_PASSWORD).userId());
    }

    @Test
    void aStudentCannotResetItsOwnPassword() {
        svc.createStudent("sp1", "st1", "stuone", STUDENT_PASSWORD);
        assertRejected(() -> svc.resetStudentPassword("st1", "st1", "self-reset-1"),
                "student does not belong to this parent");
    }

    @Test
    void resetRejectsUnknownStudent() {
        assertRejected(() -> svc.resetStudentPassword("sp1", "nobody", STUDENT_PASSWORD),
                "student does not belong to this parent");
    }

    @Test
    void studentPasswordMustBeSixToThirtyTwoCharsAndNotTheLoginName() {
        svc.createStudent("sp1", "st1", "stuone", STUDENT_PASSWORD);
        String rule = "password must be 6-32 characters and differ from the login name";
        assertRejected(() -> svc.resetStudentPassword("sp1", "st1", "12345"), rule);
        assertRejected(() -> svc.resetStudentPassword("sp1", "st1", "x".repeat(33)), rule);
        assertRejected(() -> svc.resetStudentPassword("sp1", "st1", "stuone"), rule);
        assertRejected(() -> svc.createStudent("sp1", "st2", "stutwo", "12345"), rule);

        svc.resetStudentPassword("sp1", "st1", "123456");
        assertEquals("st1", svc.login("stuone", "123456").userId());
        svc.resetStudentPassword("sp1", "st1", "x".repeat(32));
        assertEquals("st1", svc.login("stuone", "x".repeat(32)).userId());
    }

    @Test
    void studentLoginNameMustBeFourToSixteenLowercaseLettersOrDigits() {
        String rule = "login name must be 4-16 lowercase letters or digits";
        assertRejected(() -> svc.createStudent("sp1", "st1", "abc", STUDENT_PASSWORD), rule);
        assertRejected(() -> svc.createStudent("sp1", "st1", "support", STUDENT_PASSWORD), rule);
        assertRejected(() -> svc.createStudent("sp1", "st1", "stu-one", STUDENT_PASSWORD), rule);
        assertRejected(() -> svc.createStudent("sp1", "st1", "x".repeat(17), STUDENT_PASSWORD), rule);
    }

    @Test
    void studentLoginNameIsNormalisedToLowercaseAndUniqueAcrossCase() {
        svc.createStudent("sp1", "st1", "StuOne", STUDENT_PASSWORD);
        assertEquals("st1", svc.login("stuone", STUDENT_PASSWORD).userId());
        IdentityException e = assertThrows(IdentityException.class,
                () -> svc.createStudent("sp2", "st2", "STUONE", STUDENT_PASSWORD));
        assertEquals(IdentityException.LOGIN_NAME_TAKEN, e.getCode());
    }

    @Test
    void studentLoginNameIsGloballyUnique() {
        svc.createStudent("sp1", "st1", "stuone", STUDENT_PASSWORD);
        assertRejected(() -> svc.createStudent("sp2", "st2", "stuone", STUDENT_PASSWORD),
                "login name already in use");
    }

    @Test
    void studentLoginNameCannotReuseAParentLoginName() {
        assertRejected(() -> svc.createStudent("sp1", "st1", "parentone", STUDENT_PASSWORD),
                "login name already in use");
        // 唯一判定失败时不占用席位，也不留下账号。
        assertEquals(0, svc.seatsUsed("sp1"));
    }

    @Test
    void failedStudentLoginLocksTheStudentAfterFiveTries() {
        svc.createStudent("sp1", "st1", "stuone", STUDENT_PASSWORD);
        for (int i = 0; i < 5; i++) {
            assertCode(CredentialException.INVALID_CREDENTIALS, () -> svc.login("stuone", "wrong-pass-9"));
        }
        assertCode(CredentialException.LOCKED, () -> svc.login("stuone", STUDENT_PASSWORD));
        clock.set(clock.get().plus(Duration.ofMinutes(16)));
        assertEquals("st1", svc.login("stuone", STUDENT_PASSWORD).userId());
    }

    @Test
    void resetDoesNotClearAnExistingLock() {
        svc.createStudent("sp1", "st1", "stuone", STUDENT_PASSWORD);
        for (int i = 0; i < 5; i++) {
            assertCode(CredentialException.INVALID_CREDENTIALS, () -> svc.login("stuone", "wrong-pass-9"));
        }
        svc.resetStudentPassword("sp1", "st1", "new-stu-pass");
        assertCode(CredentialException.LOCKED, () -> svc.login("stuone", "new-stu-pass"));
    }
}
