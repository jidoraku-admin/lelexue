package jidoraku.lelexue.identity;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockMvcRequestBuilders;
import org.springframework.test.web.servlet.request.RequestPostProcessor;

import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** 开关开启时：连续 5 次错口令锁定（口令正确也拒绝），以及会话刷新后旧令牌失效（S-17-d）。 */
@SpringBootTest(properties = {"LELEXUE_SVC_KEY_MATH=test-service-key", "identity.student-login-enabled=true"})
@AutoConfigureMockMvc
class StudentLoginLockoutApiTest {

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

    private ResultActions post(String path, String json) throws Exception {
        return mvc.perform(MockMvcRequestBuilders.post(path).with(svc())
                .contentType(MediaType.APPLICATION_JSON).content(json));
    }

    private ResultActions login(String name, String password) throws Exception {
        return post("/api/identity/login",
                "{\"type\":\"student\",\"loginName\":\"" + name + "\",\"password\":\"" + password + "\"}");
    }

    @BeforeEach
    void setUp() throws Exception {
        flyway.clean();
        flyway.migrate();
        post("/api/identity/parents", "{\"userId\":\"lk-p1\"}").andExpect(status().isCreated());
        post("/api/identity/parents/lk-p1/students",
                "{\"studentId\":\"lk-s1\",\"loginName\":\"lkstudent\",\"password\":\"stu-pass-1\"}")
                .andExpect(status().isCreated());
    }

    @Test
    void fiveWrongPasswordsLockStudentEvenForCorrectPassword() throws Exception {
        for (int i = 0; i < 5; i++) {
            login("lkstudent", "wrong-pass-1").andExpect(status().isUnauthorized());
        }
        login("lkstudent", "stu-pass-1").andExpect(status().isLocked());
    }

    @Test
    void refreshInvalidatesOldToken() throws Exception {
        String body = login("lkstudent", "stu-pass-1").andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        String old = new ObjectMapper().readTree(body).get("sessionToken").asText();
        post("/api/identity/sessions/refresh", "{\"sessionToken\":\"" + old + "\"}").andExpect(status().isOk());
        post("/api/identity/sessions/refresh", "{\"sessionToken\":\"" + old + "\"}")
                .andExpect(status().isUnauthorized());
    }
}
