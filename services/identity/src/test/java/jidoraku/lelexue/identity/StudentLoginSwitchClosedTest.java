package jidoraku.lelexue.identity;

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

/** 上线开关关闭（生产默认）时：学生登录 403，家长登录不受影响（S-17-d）。 */
@SpringBootTest(properties = {"LELEXUE_SVC_KEY_MATH=test-service-key", "identity.student-login-enabled=false"})
@AutoConfigureMockMvc
class StudentLoginSwitchClosedTest {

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

    @BeforeEach
    void setUp() throws Exception {
        flyway.clean();
        flyway.migrate();
        post("/api/identity/parents", "{\"userId\":\"sw-p1\"}").andExpect(status().isCreated());
        post("/api/identity/parents/sw-p1/credential",
                "{\"loginName\":\"swparent\",\"password\":\"correct-horse-1\"}").andExpect(status().isOk());
        post("/api/identity/parents/sw-p1/students",
                "{\"studentId\":\"sw-s1\",\"loginName\":\"swstudent\",\"password\":\"stu-pass-1\"}")
                .andExpect(status().isCreated());
    }

    @Test
    void studentLoginIsClosedEvenWithCorrectPassword() throws Exception {
        post("/api/identity/login", "{\"type\":\"student\",\"loginName\":\"swstudent\",\"password\":\"stu-pass-1\"}")
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error").value("student_login_closed"))
                .andExpect(jsonPath("$.sessionToken").doesNotExist());
    }

    @Test
    void parentLoginUnaffected() throws Exception {
        post("/api/identity/login", "{\"type\":\"parent\",\"loginName\":\"swparent\",\"password\":\"correct-horse-1\"}")
                .andExpect(status().isOk()).andExpect(jsonPath("$.kind").value("PARENT"));
    }
}
