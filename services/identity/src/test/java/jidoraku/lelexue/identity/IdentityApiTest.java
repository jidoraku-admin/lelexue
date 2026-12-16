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

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest(properties = "LELEXUE_SVC_KEY_MATH=test-service-key")
@AutoConfigureMockMvc
class IdentityApiTest {

    private static final String TEST_KEY = "test-service-key";
    private static final String VALID_CALLER = "math";

    @Autowired
    private MockMvc mvc;

    @Autowired
    private Flyway flyway;

    @Autowired
    private SessionService sessions;

    private RequestPostProcessor as(String userId, AccountKind kind) {
        String token = sessions.issue(userId, kind).token();
        return request -> {
            request.addHeader(IdentityController.SESSION_HEADER, token);
            return request;
        };
    }

    private static RequestPostProcessor svc() {
        return headers(VALID_CALLER, TEST_KEY);
    }

    private static RequestPostProcessor headers(String caller, String key) {
        return request -> {
            if (caller != null) {
                request.addHeader("X-Lelexue-Caller", caller);
                request.addHeader("X-Lelexue-Service-Name", caller);
            }
            if (key != null) {
                request.addHeader("X-Lelexue-Service-Key", key);
            }
            return request;
        };
    }

    @BeforeEach
    void resetSchema() {
        flyway.clean();
        flyway.migrate();
    }

    @Test
    void parentCreatesStudentAndSeatsCount() throws Exception {
        mvc.perform(post("/api/identity/parents").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"userId\":\"api-p1\"}")).andExpect(status().isCreated());
        mvc.perform(post("/api/identity/parents/api-p1/students").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"studentId\":\"api-s1\",\"loginName\":\"apistu1\"}")).andExpect(status().isCreated());
        mvc.perform(get("/api/identity/parents/api-p1/seats").with(svc())).andExpect(jsonPath("$.used").value(1));
    }

    @Test
    void duplicateLoginNameIs409AndReservedIs400AndUnknownStudentIs404() throws Exception {
        mvc.perform(post("/api/identity/parents").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"userId\":\"api-p9\"}"));
        mvc.perform(post("/api/identity/parents/api-p9/students").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"studentId\":\"api-p9-s1\",\"loginName\":\"Apidup1\"}")).andExpect(status().isCreated());
        mvc.perform(post("/api/identity/parents/api-p9/students").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"studentId\":\"api-p9-s2\",\"loginName\":\"apidup1\"}"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("login_name_taken"));
        mvc.perform(post("/api/identity/parents/api-p9/students").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"studentId\":\"api-p9-s3\",\"loginName\":\"admin\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("bad_request"));
        mvc.perform(post("/api/identity/parents/api-p9/students/nobody/password").with(svc())
                .contentType(MediaType.APPLICATION_JSON).content("{\"password\":\"abcdef12\"}"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.error").value("not_found"));
    }

    @Test
    void fourthStudentIsRejectedWith409NoSeat() throws Exception {
        mvc.perform(post("/api/identity/parents").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"userId\":\"api-p2\"}"));
        for (int i = 1; i <= 3; i++) {
            mvc.perform(post("/api/identity/parents/api-p2/students").with(svc()).contentType(MediaType.APPLICATION_JSON)
                    .content("{\"studentId\":\"api-p2-s" + i + "\",\"loginName\":\"apip2s" + i + "\"}"));
        }
        mvc.perform(post("/api/identity/parents/api-p2/students").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"studentId\":\"api-p2-s4\",\"loginName\":\"apip2s4\"}"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("no_seat"));
    }

    @Test
    void studentInheritsEntitlement() throws Exception {
        mvc.perform(post("/api/identity/parents").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"userId\":\"api-p3\"}"));
        mvc.perform(put("/api/identity/parents/api-p3/entitlement").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"paid\":true,\"trialActive\":false}")).andExpect(status().isOk());
        mvc.perform(post("/api/identity/parents/api-p3/students").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"studentId\":\"api-p3-s1\",\"loginName\":\"apip3s1\"}"));
        mvc.perform(get("/api/identity/accounts/api-p3-s1/entitlement").with(svc()).with(as("api-p3-s1", AccountKind.STUDENT)))
                .andExpect(jsonPath("$.active").value(true));
    }

    @Test
    void requestWithoutServiceKeyIsRejected() throws Exception {
        mvc.perform(get("/api/identity/parents/x/seats"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("unauthorized"));
    }

    @Test
    void wrongKeyIsRejected() throws Exception {
        mvc.perform(get("/api/identity/parents/x/seats").with(headers("math", "wrong")))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void keyOfAnotherServiceIsRejected() throws Exception {
        mvc.perform(get("/api/identity/parents/x/seats").with(headers("chinese", TEST_KEY)))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void callerNotInAllowListIsRejected() throws Exception {
        mvc.perform(get("/api/identity/parents/x/seats").with(headers("physics", TEST_KEY)))
                .andExpect(status().isUnauthorized());
    }
}