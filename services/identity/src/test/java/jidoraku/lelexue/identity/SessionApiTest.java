package jidoraku.lelexue.identity;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.RequestPostProcessor;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** 会话签发、刷新、登出（S-31-a）。 */
@SpringBootTest(properties = "LELEXUE_SVC_KEY_MATH=test-service-key")
@AutoConfigureMockMvc
class SessionApiTest {

    private static final String PASSWORD = "correct-horse-1";

    @Autowired
    private MockMvc mvc;
    @Autowired
    private Flyway flyway;
    @Autowired
    private javax.sql.DataSource dataSource;

    private static RequestPostProcessor svc() {
        return request -> {
            request.addHeader("X-Lelexue-Caller", "math");
            request.addHeader("X-Lelexue-Service-Name", "math");
            request.addHeader("X-Lelexue-Service-Key", "test-service-key");
            return request;
        };
    }

    @BeforeEach
    void resetSchema() throws Exception {
        flyway.clean();
        flyway.migrate();
        mvc.perform(post("/api/identity/parents").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"userId\":\"sess-p1\"}")).andExpect(status().isCreated());
        mvc.perform(post("/api/identity/parents/sess-p1/credential").with(svc())
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"loginName\":\"sessparent\",\"password\":\"" + PASSWORD + "\"}"))
                .andExpect(status().isOk());
    }

    private String login() throws Exception {
        String body = mvc.perform(post("/api/identity/login").with(svc()).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"type\":\"parent\",\"loginName\":\"sessparent\",\"password\":\"" + PASSWORD + "\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.sessionToken").isNotEmpty())
                .andReturn().getResponse().getContentAsString();
        JsonNode n = new ObjectMapper().readTree(body);
        return n.get("sessionToken").asText();
    }

    private org.springframework.test.web.servlet.ResultActions call(String path, String token) throws Exception {
        return mvc.perform(post("/api/identity/sessions/" + path).with(svc())
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"sessionToken\":\"" + token + "\"}"));
    }

    @Test
    void refreshRotatesTokenAndInvalidatesTheOldOne() throws Exception {
        String t1 = login();
        String body = call("refresh", t1).andExpect(status().isOk())
                .andExpect(jsonPath("$.userId").value("sess-p1"))
                .andExpect(jsonPath("$.kind").value("PARENT"))
                .andReturn().getResponse().getContentAsString();
        String t2 = new ObjectMapper().readTree(body).get("sessionToken").asText();
        assertNotEquals(t1, t2);
        call("refresh", t1).andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("invalid_session"));
        call("refresh", t2).andExpect(status().isOk());
    }

    @Test
    void logoutRevokesAndIsIdempotent() throws Exception {
        String t = login();
        call("logout", t).andExpect(status().isOk());
        call("logout", t).andExpect(status().isOk());
        call("refresh", t).andExpect(status().isUnauthorized());
    }

    @Test
    void unknownTokenIsRejected() throws Exception {
        call("refresh", "no-such-token").andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("invalid_session"));
    }

    @Test
    void expiredSessionIsRejected() {
        Instant t0 = Instant.now();
        SessionService past = new SessionService(dataSource, Duration.ofMinutes(10),
                Clock.fixed(t0.minus(Duration.ofHours(1)), ZoneOffset.UTC));
        SessionService.Session s = past.issue("sess-p1", AccountKind.PARENT);
        SessionService now = new SessionService(dataSource, Duration.ofMinutes(10), Clock.fixed(t0, ZoneOffset.UTC));
        CredentialException e = assertThrows(CredentialException.class, () -> now.validate(s.token()));
        assertEquals("invalid_session", e.getCode());
    }

    @Test
    void revokeAllKeepsTheExceptedToken() {
        SessionService svc = new SessionService(dataSource, Duration.ofMinutes(10), Clock.systemUTC());
        SessionService.Session a = svc.issue("sess-p1", AccountKind.PARENT);
        SessionService.Session b = svc.issue("sess-p1", AccountKind.PARENT);
        assertEquals(1, svc.revokeAll("sess-p1", a.token()));
        svc.validate(a.token());
        assertThrows(CredentialException.class, () -> svc.validate(b.token()));
    }

    private int auditCount(String where) throws Exception {
        try (var c = dataSource.getConnection(); var st = c.createStatement();
             var rs = st.executeQuery("SELECT COUNT(*) FROM identity_login_audit WHERE " + where)) {
            rs.next();
            return rs.getInt(1);
        }
    }

    /** S-31-c：HTTP 登录写一条审计（UserId、来源 IP）；刷新、登出不新增登录审计；表中无口令与令牌。 */
    @Test
    void loginIsAuditedOnceAndRefreshLogoutAddNoLoginAudit() throws Exception {
        String t1 = login();
        assertEquals(1, auditCount("success = 1 AND user_id = 'sess-p1' AND source_ip IS NOT NULL"));
        String t2 = new ObjectMapper().readTree(call("refresh", t1).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString()).get("sessionToken").asText();
        call("logout", t2).andExpect(status().isOk());
        call("refresh", "no-such-token").andExpect(status().isUnauthorized());
        assertEquals(1, auditCount("1 = 1"));
        try (var c = dataSource.getConnection(); var st = c.createStatement();
             var rs = st.executeQuery("SELECT user_id, source_ip FROM identity_login_audit")) {
            while (rs.next()) {
                for (int i = 1; i <= 2; i++) {
                    String v = String.valueOf(rs.getString(i));
                    assertEquals(false, v.contains(PASSWORD) || v.contains(t1) || v.contains(t2));
                }
            }
        }
    }
}
