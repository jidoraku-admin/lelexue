package jidoraku.lelexue.identity;

import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.RequestPostProcessor;

import javax.sql.DataSource;
import java.time.Clock;
import java.time.Duration;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** S-48-a：accounts/{userId}/ 查询接口的会话校验。无令牌、过期令牌、他人令牌被拒，本人令牌通过。 */
@SpringBootTest(properties = "LELEXUE_SVC_KEY_MATH=test-service-key")
@AutoConfigureMockMvc
class AccountQuerySessionGuardTest {

    private static final String[] PATHS = {"minor-state", "playtime-config", "entitlement"};

    @Autowired private MockMvc mvc;
    @Autowired private Flyway flyway;
    @Autowired private SessionService sessions;
    @Autowired private DataSource dataSource;

    private static RequestPostProcessor svc() {
        return request -> {
            request.addHeader("X-Lelexue-Caller", "math");
            request.addHeader("X-Lelexue-Service-Name", "math");
            request.addHeader("X-Lelexue-Service-Key", "test-service-key");
            return request;
        };
    }

    private static RequestPostProcessor token(String t) {
        return request -> {
            request.addHeader(IdentityController.SESSION_HEADER, t);
            return request;
        };
    }

    @BeforeEach
    void setUp() throws Exception {
        flyway.clean();
        flyway.migrate();
        mvc.perform(post("/api/identity/parents").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"userId\":\"g-p1\"}")).andExpect(status().isCreated());
        for (String id : new String[] {"g-s1", "g-s2"}) {
            mvc.perform(post("/api/identity/parents/g-p1/students").with(svc()).contentType(MediaType.APPLICATION_JSON)
                    .content("{\"studentId\":\"" + id + "\",\"loginName\":\"" + id.replace("-", "") + "x\"}"))
                    .andExpect(status().isCreated());
        }
    }

    private String url(String userId, String leaf) {
        return "/api/identity/accounts/" + userId + "/" + leaf;
    }

    @Test
    void missingTokenIs401() throws Exception {
        for (String leaf : PATHS) {
            mvc.perform(get(url("g-s1", leaf)).with(svc()))
                    .andExpect(status().isUnauthorized())
                    .andExpect(jsonPath("$.error").value("invalid_session"));
        }
    }

    @Test
    void garbageTokenIs401() throws Exception {
        for (String leaf : PATHS) {
            mvc.perform(get(url("g-s1", leaf)).with(svc()).with(token("not-a-real-token")))
                    .andExpect(status().isUnauthorized());
        }
    }

    @Test
    void expiredTokenIs401() throws Exception {
        SessionService expiring = new SessionService(dataSource, Duration.ofMinutes(-1), Clock.systemUTC());
        String expired = expiring.issue("g-s1", AccountKind.STUDENT).token();
        for (String leaf : PATHS) {
            mvc.perform(get(url("g-s1", leaf)).with(svc()).with(token(expired)))
                    .andExpect(status().isUnauthorized())
                    .andExpect(jsonPath("$.error").value("invalid_session"));
        }
    }

    @Test
    void revokedTokenIs401() throws Exception {
        String t = sessions.issue("g-s1", AccountKind.STUDENT).token();
        sessions.logout(t);
        mvc.perform(get(url("g-s1", "minor-state")).with(svc()).with(token(t)))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void otherUsersTokenIs403ForAllThree() throws Exception {
        String other = sessions.issue("g-s2", AccountKind.STUDENT).token();
        for (String leaf : PATHS) {
            mvc.perform(get(url("g-s1", leaf)).with(svc()).with(token(other)))
                    .andExpect(status().isForbidden())
                    .andExpect(jsonPath("$.error").value("forbidden"));
        }
    }

    @Test
    void parentTokenDoesNotReadChildByDefault() throws Exception {
        String parent = sessions.issue("g-p1", AccountKind.PARENT).token();
        mvc.perform(get(url("g-s1", "minor-state")).with(svc()).with(token(parent)))
                .andExpect(status().isForbidden());
    }

    @Test
    void ownTokenPasses() throws Exception {
        String t = sessions.issue("g-s1", AccountKind.STUDENT).token();
        mvc.perform(get(url("g-s1", "minor-state")).with(svc()).with(token(t)))
                .andExpect(status().isOk()).andExpect(jsonPath("$.minor").value(true));
        mvc.perform(get(url("g-s1", "entitlement")).with(svc()).with(token(t)))
                .andExpect(status().isOk());
        // 本人令牌通过会话校验；未配置时长数值时由业务返回 404，而不是 401/403。
        mvc.perform(get(url("g-s1", "playtime-config")).with(svc()).with(token(t)))
                .andExpect(status().isNotFound());
    }
}
