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
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** S-51-b：家长名下学生列表接口（成长一页家长视图）。 */
@SpringBootTest(properties = "LELEXUE_SVC_KEY_MATH=test-service-key")
@AutoConfigureMockMvc
class LinkedStudentsApiTest {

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
        return request -> {
            request.addHeader("X-Lelexue-Caller", "math");
            request.addHeader("X-Lelexue-Service-Name", "math");
            request.addHeader("X-Lelexue-Service-Key", "test-service-key");
            return request;
        };
    }

    @BeforeEach
    void setUp() throws Exception {
        flyway.clean();
        flyway.migrate();
        for (String p : new String[] {"ls-p1", "ls-p2"}) {
            mvc.perform(post("/api/identity/parents").with(svc()).contentType(MediaType.APPLICATION_JSON)
                    .content("{\"userId\":\"" + p + "\"}")).andExpect(status().isCreated());
        }
        mvc.perform(post("/api/identity/parents/ls-p1/students").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"studentId\":\"ls-s1\",\"loginName\":\"lsstu1\"}")).andExpect(status().isCreated());
        mvc.perform(post("/api/identity/parents/ls-p1/students").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"studentId\":\"ls-s2\",\"loginName\":\"lsstu2\"}")).andExpect(status().isCreated());
    }

    @Test
    void parentSeesOwnStudentsOnly() throws Exception {
        mvc.perform(get("/api/identity/parents/ls-p1/students").with(svc()).with(as("ls-p1", AccountKind.PARENT)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(2))
                .andExpect(jsonPath("$[0].userId").value("ls-s1"))
                .andExpect(jsonPath("$[0].loginName").value("lsstu1"));
        mvc.perform(get("/api/identity/parents/ls-p2/students").with(svc()).with(as("ls-p2", AccountKind.PARENT)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(0));
    }

    @Test
    void otherParentForbiddenAndNoTokenUnauthorized() throws Exception {
        mvc.perform(get("/api/identity/parents/ls-p1/students").with(svc()).with(as("ls-p2", AccountKind.PARENT)))
                .andExpect(status().isForbidden());
        mvc.perform(get("/api/identity/parents/ls-p1/students").with(svc()))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void unlinkedStudentDisappears() throws Exception {
        mvc.perform(post("/api/identity/parents/ls-p1/students/ls-s1/unlink").with(svc()))
                .andExpect(status().isOk());
        mvc.perform(get("/api/identity/parents/ls-p1/students").with(svc()).with(as("ls-p1", AccountKind.PARENT)))
                .andExpect(jsonPath("$.length()").value(1))
                .andExpect(jsonPath("$[0].userId").value("ls-s2"));
    }
}
