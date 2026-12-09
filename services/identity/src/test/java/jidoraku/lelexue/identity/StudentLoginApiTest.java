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

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** 学生登录接入 S-15 login 接口（S-17-c）：家长建号设口令，学生用登录名与口令经 HTTP 登录。 */
@SpringBootTest(properties = "LELEXUE_SVC_KEY_MATH=test-service-key")
@AutoConfigureMockMvc
class StudentLoginApiTest {

    private static final String PARENT_PASSWORD = "correct-horse-1";
    private static final String STUDENT_PASSWORD = "stu-pass-1";

    @Autowired
    private MockMvc mvc;
    @Autowired
    private Flyway flyway;
    @Autowired
    private javax.sql.DataSource dataSource;
    @Autowired
    private IdentityService identityService;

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

    private ResultActions login(String type, String name, String password) throws Exception {
        return post("/api/identity/login",
                "{\"type\":\"" + type + "\",\"loginName\":\"" + name + "\",\"password\":\"" + password + "\"}");
    }

    @BeforeEach
    void setUp() throws Exception {
        flyway.clean();
        flyway.migrate();
        post("/api/identity/parents", "{\"userId\":\"sl-p1\"}").andExpect(status().isCreated());
        post("/api/identity/parents/sl-p1/credential",
                "{\"loginName\":\"slparent\",\"password\":\"" + PARENT_PASSWORD + "\"}").andExpect(status().isOk());
        post("/api/identity/parents/sl-p1/students",
                "{\"studentId\":\"sl-s1\",\"loginName\":\"slstudent\",\"password\":\"" + STUDENT_PASSWORD + "\"}")
                .andExpect(status().isCreated());
    }

    @Test
    void studentLogsInAndGetsStudentSession() throws Exception {
        String body = login("student", "SLStudent", STUDENT_PASSWORD).andExpect(status().isOk())
                .andExpect(jsonPath("$.userId").value("sl-s1"))
                .andExpect(jsonPath("$.kind").value("STUDENT"))
                .andExpect(jsonPath("$.sessionToken").isNotEmpty())
                .andReturn().getResponse().getContentAsString();
        String token = new ObjectMapper().readTree(body).get("sessionToken").asText();
        post("/api/identity/sessions/refresh", "{\"sessionToken\":\"" + token + "\"}")
                .andExpect(status().isOk()).andExpect(jsonPath("$.kind").value("STUDENT"));
    }

    /** S-19-c：login/refresh 对学生返回已设置学段，未设置或家长为 null。 */
    @Test
    void loginAndRefreshReturnStudentStage() throws Exception {
        login("student", "slstudent", STUDENT_PASSWORD).andExpect(status().isOk())
                .andExpect(jsonPath("$.stage").doesNotExist());
        identityService.setStage("sl-s1", "junior");
        String body = login("student", "slstudent", STUDENT_PASSWORD).andExpect(status().isOk())
                .andExpect(jsonPath("$.stage").value("junior"))
                .andReturn().getResponse().getContentAsString();
        String token = new ObjectMapper().readTree(body).get("sessionToken").asText();
        post("/api/identity/sessions/refresh", "{\"sessionToken\":\"" + token + "\"}")
                .andExpect(status().isOk()).andExpect(jsonPath("$.stage").value("junior"));
        login("parent", "slparent", PARENT_PASSWORD).andExpect(status().isOk())
                .andExpect(jsonPath("$.stage").doesNotExist());
    }

    @Test
    void wrongPasswordAndWrongTypeAreRejectedWithoutSession() throws Exception {
        login("student", "slstudent", "wrong-pass-1").andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("invalid_credentials"))
                .andExpect(jsonPath("$.sessionToken").doesNotExist());
        login("parent", "slstudent", STUDENT_PASSWORD).andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("invalid_credentials"));
        login("student", "slparent", PARENT_PASSWORD).andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("invalid_credentials"));
    }

    @Test
    void studentWithoutPasswordCannotLoginUntilParentSetsOne() throws Exception {
        post("/api/identity/parents/sl-p1/students", "{\"studentId\":\"sl-s2\",\"loginName\":\"slstudent2\"}")
                .andExpect(status().isCreated());
        login("student", "slstudent2", STUDENT_PASSWORD).andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("invalid_credentials"));
        post("/api/identity/parents/sl-p1/students/sl-s2/password", "{\"password\":\"" + STUDENT_PASSWORD + "\"}")
                .andExpect(status().isOk());
        login("student", "slstudent2", STUDENT_PASSWORD).andExpect(status().isOk())
                .andExpect(jsonPath("$.userId").value("sl-s2"));
    }

    @Test
    void parentResetChangesPasswordForLogin() throws Exception {
        post("/api/identity/parents/sl-p1/students/sl-s1/password", "{\"password\":\"new-pass-99\"}")
                .andExpect(status().isOk());
        login("student", "slstudent", STUDENT_PASSWORD).andExpect(status().isUnauthorized());
        login("student", "slstudent", "new-pass-99").andExpect(status().isOk());
    }

    @Test
    void studentLoginIsAuditedWithoutPassword() throws Exception {
        login("student", "slstudent", STUDENT_PASSWORD).andExpect(status().isOk());
        try (var c = dataSource.getConnection(); var st = c.createStatement();
             var rs = st.executeQuery(
                     "SELECT COUNT(*) FROM identity_login_audit WHERE success = 1 AND user_id = 'sl-s1'")) {
            rs.next();
            assertEquals(1, rs.getInt(1));
        }
    }
}
