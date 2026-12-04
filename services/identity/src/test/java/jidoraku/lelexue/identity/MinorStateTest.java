package jidoraku.lelexue.identity;

import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class MinorStateTest {

    private IdentityService svc;
    private DriverManagerDataSource ds;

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
        svc = new IdentityService(ds, 3);
        svc.registerParent("p1", null);
        svc.createStudent("p1", "s1", "stu1");
    }

    @Test
    void parentIsAdult() {
        MinorState s = svc.getMinorState("p1", 2026);
        assertFalse(s.minor());
        assertEquals("adult", s.source());
        assertTrue(s.restrictions().isEmpty());
    }

    @Test
    void studentWithoutBirthYearDefaultsToMinor() {
        MinorState s = svc.getMinorState("s1", 2026);
        assertTrue(s.minor());
        assertEquals("default", s.source());
        assertEquals(MinorState.MINOR_RESTRICTIONS, s.restrictions());
    }

    @Test
    void boundaryYears() {
        svc.setBirthYear("p1", "s1", 2010, 2026);
        assertTrue(svc.getMinorState("s1", 2026).minor());
        svc.setBirthYear("p1", "s1", 2009, 2026);
        MinorState s = svc.getMinorState("s1", 2026);
        assertFalse(s.minor());
        assertEquals("birthYear", s.source());
        assertEquals(List.of(), s.restrictions());
    }

    @Test
    void birthYearRangeChecked() {
        assertThrows(IdentityException.class, () -> svc.setBirthYear("p1", "s1", 2027, 2026));
        assertThrows(IdentityException.class, () -> svc.setBirthYear("p1", "s1", 1925, 2026));
        svc.setBirthYear("p1", "s1", 1926, 2026);
    }

    @Test
    void onlyOwnParentCanSetAndAuditIsWritten() throws Exception {
        svc.registerParent("p2", null);
        IdentityException e = assertThrows(IdentityException.class, () -> svc.setBirthYear("p2", "s1", 2015, 2026));
        assertEquals(IdentityException.NOT_FOUND, e.getCode());
        svc.setBirthYear("p1", "s1", 2015, 2026);
        try (var c = ds.getConnection();
             var rs = c.createStatement().executeQuery(
                     "SELECT operator_id, target_id FROM identity_birth_year_audit")) {
            assertTrue(rs.next());
            assertEquals("p1", rs.getString(1));
            assertEquals("s1", rs.getString(2));
            assertFalse(rs.next());
        }
    }

    @Test
    void unknownUserNotFound() {
        assertEquals(IdentityException.NOT_FOUND,
                assertThrows(IdentityException.class, () -> svc.getMinorState("nobody", 2026)).getCode());
    }
}
