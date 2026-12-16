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
import org.springframework.test.web.servlet.request.RequestPostProcessor;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** S-46-b：防沉迷时长配置下发接口。数值只由运营配置，测试里的数字仅为测试输入。 */
@SpringBootTest(properties = "LELEXUE_SVC_KEY_MATH=test-service-key")
@AutoConfigureMockMvc
class PlaytimeConfigApiTest {

    private static final String CFG = "/api/identity/accounts/%s/playtime-config";
    private static final String ADMIN = "/api/identity/admin/playtime-config";
    private static final String OK_JSON = "{\"dailyLimitMinutes\":40,\"reminderLeadMinutes\":5}";

    @Autowired private MockMvc mvc;
    @Autowired private Flyway flyway;
    @Autowired private IdentityService identity;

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
        mvc.perform(post("/api/identity/parents").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"userId\":\"pt-p1\"}")).andExpect(status().isCreated());
        mvc.perform(post("/api/identity/parents/pt-p1/students").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"studentId\":\"pt-s1\",\"loginName\":\"ptstudent1\"}")).andExpect(status().isCreated());
        mvc.perform(post("/api/identity/parents/pt-p1/credential").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"loginName\":\"ptparent\",\"password\":\"parent-pass-1234\"}")).andExpect(status().isOk());
        identity.registerOperator("op-pt", "ptoperator1", "operator-pass-1");
    }

    private String login(String name, String password, String type) throws Exception {
        String typePart = type == null ? "" : "\"type\":\"" + type + "\",";
        String body = mvc.perform(post("/api/identity/login").with(svc()).contentType(MediaType.APPLICATION_JSON)
                        .content("{" + typePart + "\"loginName\":\"" + name + "\",\"password\":\"" + password + "\"}"))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
        return new ObjectMapper().readTree(body).get("sessionToken").asText();
    }

    private ResultActions configure(String token, String json) throws Exception {
        var req = put(ADMIN).with(svc()).contentType(MediaType.APPLICATION_JSON).content(json);
        if (token != null) {
            req = req.header("X-Lelexue-Operator-Token", token);
        }
        return mvc.perform(req);
    }

    @Test
    void notConfiguredReturnsNotFound() throws Exception {
        mvc.perform(get(CFG.formatted("pt-s1")).with(svc()).with(as("pt-s1", AccountKind.STUDENT))).andExpect(status().isNotFound());
    }

    @Test
    void operatorConfiguresAndMinorStudentReads() throws Exception {
        String op = login("ptoperator1", "operator-pass-1", null);
        configure(op, OK_JSON).andExpect(status().isOk());
        mvc.perform(get(CFG.formatted("pt-s1")).with(svc()).with(as("pt-s1", AccountKind.STUDENT))).andExpect(status().isOk())
                .andExpect(jsonPath("$.dailyLimitMinutes").value(40))
                .andExpect(jsonPath("$.reminderLeadMinutes").value(5));
        configure(op, "{\"dailyLimitMinutes\":30,\"reminderLeadMinutes\":3}").andExpect(status().isOk());
        mvc.perform(get(CFG.formatted("pt-s1")).with(svc()).with(as("pt-s1", AccountKind.STUDENT)))
                .andExpect(jsonPath("$.dailyLimitMinutes").value(30));
    }

    @Test
    void adultAndUnknownAccountsGetNotFound() throws Exception {
        String op = login("ptoperator1", "operator-pass-1", null);
        configure(op, OK_JSON).andExpect(status().isOk());
        mvc.perform(get(CFG.formatted("pt-p1")).with(svc()).with(as("pt-p1", AccountKind.PARENT))).andExpect(status().isNotFound());
        mvc.perform(get(CFG.formatted("nobody")).with(svc()).with(as("nobody", AccountKind.STUDENT))).andExpect(status().isNotFound());
        mvc.perform(put("/api/identity/parents/pt-p1/students/pt-s1/profile").with(svc())
                .contentType(MediaType.APPLICATION_JSON).content("{\"birthYear\":1990}")).andExpect(status().isOk());
        mvc.perform(get(CFG.formatted("pt-s1")).with(svc()).with(as("pt-s1", AccountKind.STUDENT))).andExpect(status().isNotFound());
    }

    @Test
    void nonOperatorCannotConfigure() throws Exception {
        String parent = login("ptparent", "parent-pass-1234", "parent");
        configure(parent, OK_JSON)
                .andExpect(status().isForbidden()).andExpect(jsonPath("$.error").value("forbidden"));
        configure(null, OK_JSON).andExpect(status().isForbidden());
        mvc.perform(get(CFG.formatted("pt-s1")).with(svc()).with(as("pt-s1", AccountKind.STUDENT))).andExpect(status().isNotFound());
    }

    @Test
    void invalidValuesRejected() throws Exception {
        String op = login("ptoperator1", "operator-pass-1", null);
        configure(op, "{\"dailyLimitMinutes\":0,\"reminderLeadMinutes\":0}").andExpect(status().isBadRequest());
        configure(op, "{\"dailyLimitMinutes\":10,\"reminderLeadMinutes\":10}").andExpect(status().isBadRequest());
        configure(op, "{\"dailyLimitMinutes\":10,\"reminderLeadMinutes\":-1}").andExpect(status().isBadRequest());
        configure(op, "{\"dailyLimitMinutes\":10}").andExpect(status().isBadRequest());
        mvc.perform(get(CFG.formatted("pt-s1")).with(svc()).with(as("pt-s1", AccountKind.STUDENT))).andExpect(status().isNotFound());
    }
}
