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

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** 登录与改口令接口的状态码映射：成功 200，口令错误 401，锁定 423。 */
@SpringBootTest(properties = "LELEXUE_SVC_KEY_MATH=test-service-key")
@AutoConfigureMockMvc
class CredentialApiTest {

    private static final String PASSWORD = "correct-horse-1";

    @Autowired
    private MockMvc mvc;

    @Autowired
    private Flyway flyway;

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
                .content("{\"userId\":\"capi-p1\"}")).andExpect(status().isCreated());
        mvc.perform(post("/api/identity/parents/capi-p1/credential").with(svc())
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"loginName\":\"capiparent\",\"password\":\"" + PASSWORD + "\"}"))
                .andExpect(status().isOk());
    }

    @Test
    void correctPasswordLogsInAndWrongPasswordIs401() throws Exception {
        mvc.perform(post("/api/identity/login").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"loginName\":\"capiparent\",\"password\":\"" + PASSWORD + "\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.userId").value("capi-p1"))
                .andExpect(jsonPath("$.kind").value("PARENT"));
        mvc.perform(post("/api/identity/login").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"loginName\":\"capiparent\",\"password\":\"wrong-password-9\"}"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("invalid_credentials"));
    }

    @Test
    void lockedAccountIs423() throws Exception {
        for (int i = 0; i < 5; i++) {
            mvc.perform(post("/api/identity/login").with(svc()).contentType(MediaType.APPLICATION_JSON)
                    .content("{\"loginName\":\"capilocked\",\"password\":\"wrong-password-9\"}"))
                    .andExpect(status().isUnauthorized());
        }
        mvc.perform(post("/api/identity/login").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"loginName\":\"capilocked\",\"password\":\"wrong-password-9\"}"))
                .andExpect(status().isLocked())
                .andExpect(jsonPath("$.error").value("locked"));
    }

    @Test
    void changePasswordNeedsOldPassword() throws Exception {
        mvc.perform(post("/api/identity/accounts/capi-p1/password").with(svc())
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"oldPassword\":\"wrong-password-9\",\"newPassword\":\"new-password-2\"}"))
                .andExpect(status().isUnauthorized());
        mvc.perform(post("/api/identity/accounts/capi-p1/password").with(svc())
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"oldPassword\":\"" + PASSWORD + "\",\"newPassword\":\"new-password-2\"}"))
                .andExpect(status().isOk());
    }

    @Autowired
    private SessionService sessions;

    private String changeBody(String oldPw, String keep) {
        return "{\"oldPassword\":\"" + oldPw + "\",\"newPassword\":\"new-password-2\""
                + (keep == null ? "" : ",\"keepSessionToken\":\"" + keep + "\"") + "}";
    }

    @Test
    void changePasswordRevokesOtherSessionsAndKeepsCurrent() throws Exception {
        SessionService.Session cur = sessions.issue("capi-p1", AccountKind.PARENT);
        SessionService.Session other = sessions.issue("capi-p1", AccountKind.PARENT);
        mvc.perform(post("/api/identity/accounts/capi-p1/password").with(svc())
                .contentType(MediaType.APPLICATION_JSON).content(changeBody(PASSWORD, cur.token())))
                .andExpect(status().isOk());
        sessions.validate(cur.token());
        org.junit.jupiter.api.Assertions.assertThrows(CredentialException.class, () -> sessions.validate(other.token()));
    }

    @Test
    void wrongOldPasswordKeepsAllSessions() throws Exception {
        SessionService.Session s = sessions.issue("capi-p1", AccountKind.PARENT);
        mvc.perform(post("/api/identity/accounts/capi-p1/password").with(svc())
                .contentType(MediaType.APPLICATION_JSON).content(changeBody("wrong-password-9", null)))
                .andExpect(status().isUnauthorized());
        sessions.validate(s.token());
    }

    private static final String JSON = MediaType.APPLICATION_JSON_VALUE;

    @Test
    void unknownLoginNameIs401WithSameCodeAsWrongPassword() throws Exception {
        mvc.perform(post("/api/identity/login").with(svc()).contentType(JSON)
                .content("{\"loginName\":\"nobodyhere\",\"password\":\"" + PASSWORD + "\"}"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("invalid_credentials"));
    }

    @Test
    void afterChangePasswordOldFailsAndNewLogsIn() throws Exception {
        mvc.perform(post("/api/identity/accounts/capi-p1/password").with(svc()).contentType(JSON)
                .content(changeBody(PASSWORD, null))).andExpect(status().isOk());
        mvc.perform(post("/api/identity/login").with(svc()).contentType(JSON)
                .content("{\"loginName\":\"capiparent\",\"password\":\"" + PASSWORD + "\"}"))
                .andExpect(status().isUnauthorized());
        mvc.perform(post("/api/identity/login").with(svc()).contentType(JSON)
                .content("{\"loginName\":\"capiparent\",\"password\":\"new-password-2\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.userId").value("capi-p1"));
    }

    @Test
    void weakNewPasswordIs400() throws Exception {
        mvc.perform(post("/api/identity/accounts/capi-p1/password").with(svc()).contentType(JSON)
                .content("{\"oldPassword\":\"" + PASSWORD + "\",\"newPassword\":\"abc\"}"))
                .andExpect(status().isBadRequest());
    }
}
