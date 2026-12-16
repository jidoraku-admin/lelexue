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

/** S-36-c：未成年人模式接口测试（年龄段判定与模式开关，经 HTTP 层）。 */
@SpringBootTest(properties = "LELEXUE_SVC_KEY_MATH=test-service-key")
@AutoConfigureMockMvc
class MinorStateApiTest {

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
    void resetSchema() throws Exception {
        flyway.clean();
        flyway.migrate();
        mvc.perform(post("/api/identity/parents").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"userId\":\"m-p1\"}")).andExpect(status().isCreated());
        mvc.perform(post("/api/identity/parents/m-p1/students").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"studentId\":\"m-s1\",\"loginName\":\"minorstu1\"}")).andExpect(status().isCreated());
    }

    @Test
    void studentDefaultsToMinorWithRestrictions() throws Exception {
        mvc.perform(get("/api/identity/accounts/m-s1/minor-state").with(svc()).with(as("m-s1", AccountKind.STUDENT)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.minor").value(true))
                .andExpect(jsonPath("$.source").value("default"))
                .andExpect(jsonPath("$.restrictions.length()").value(4));
    }

    @Test
    void parentIsAdult() throws Exception {
        mvc.perform(get("/api/identity/accounts/m-p1/minor-state").with(svc()).with(as("m-p1", AccountKind.PARENT)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.minor").value(false))
                .andExpect(jsonPath("$.source").value("adult"))
                .andExpect(jsonPath("$.restrictions.length()").value(0));
    }

    @Test
    void oldBirthYearTurnsMinorModeOff() throws Exception {
        mvc.perform(put("/api/identity/parents/m-p1/students/m-s1/profile").with(svc())
                .contentType(MediaType.APPLICATION_JSON).content("{\"birthYear\":1990}"))
                .andExpect(status().isOk());
        mvc.perform(get("/api/identity/accounts/m-s1/minor-state").with(svc()).with(as("m-s1", AccountKind.STUDENT)))
                .andExpect(jsonPath("$.minor").value(false))
                .andExpect(jsonPath("$.source").value("birthYear"));
    }

    @Test
    void recentBirthYearKeepsMinorMode() throws Exception {
        int year = java.time.Year.now().getValue() - 10;
        mvc.perform(put("/api/identity/parents/m-p1/students/m-s1/profile").with(svc())
                .contentType(MediaType.APPLICATION_JSON).content("{\"birthYear\":" + year + "}"))
                .andExpect(status().isOk());
        mvc.perform(get("/api/identity/accounts/m-s1/minor-state").with(svc()).with(as("m-s1", AccountKind.STUDENT)))
                .andExpect(jsonPath("$.minor").value(true))
                .andExpect(jsonPath("$.source").value("birthYear"));
    }

    @Test
    void invalidBirthYearIs400AndOtherParentIs404() throws Exception {
        mvc.perform(put("/api/identity/parents/m-p1/students/m-s1/profile").with(svc())
                .contentType(MediaType.APPLICATION_JSON).content("{\"birthYear\":1800}"))
                .andExpect(status().isBadRequest());
        mvc.perform(post("/api/identity/parents").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"userId\":\"m-p2\"}")).andExpect(status().isCreated());
        mvc.perform(put("/api/identity/parents/m-p2/students/m-s1/profile").with(svc())
                .contentType(MediaType.APPLICATION_JSON).content("{\"birthYear\":2015}"))
                .andExpect(status().isNotFound());
    }

    @Test
    void unknownUserIs404AndMissingServiceKeyIsRejected() throws Exception {
        mvc.perform(get("/api/identity/accounts/nobody/minor-state").with(svc()).with(as("nobody", AccountKind.STUDENT)))
                .andExpect(status().isNotFound());
        mvc.perform(get("/api/identity/accounts/m-s1/minor-state"))
                .andExpect(status().is4xxClientError());
    }
}
