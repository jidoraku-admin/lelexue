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

/** S-46-b：防沉迷时长配置下发接口。数值只在测试内出现，服务端没有默认值。 */
@SpringBootTest(properties = "LELEXUE_SVC_KEY_MATH=test-service-key")
@AutoConfigureMockMvc
class PlaytimeConfigApiTest {

    private static final String PATH = "/api/identity/admin/playtime-config";

    @Autowired
    private MockMvc mvc;
    @Autowired
    private Flyway flyway;
    @Autowired
    private IdentityService identity;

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
        mvc.perform(post("/api/identity/parents/pt-p1/credential").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"loginName\":\"ptparent\",\"password\":\"correct-horse-1\"}")).andExpect(status().isOk());
        mvc.perform(post("/api/identity/parents/pt-p1/students").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"studentId\":\"pt-s1\",\"loginName\":\"ptstu1\"}")).andExpect(status().isCreated());
        identity.registerOperator("pt-op", "ptoperator1", "operator-pass-1");
    }

    private String login(String name, String password) throws Exception {
        String body = mvc.perform(post("/api/identity/login").with(svc()).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"loginName\":\"" + name + "\",\"password\":\"" + password + "\"}"))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
        return new ObjectMapper().readTree(body).get("sessionToken").asText();
    }

    private ResultActions setConfig(String token, String json) throws Exception {
        var req = put(PATH).with(svc()).contentType(MediaType.APPLICATION_JSON).content(json);
        if (token != null) {
            req = req.header("X-Lelexue-Operator-Token", token);
        }
        return mvc.perform(req);
    }

    @Test
    void noConfigMeansNoContent() throws Exception {
        mvc.perform(get("/api/identity/accounts/pt-s1/playtime-config").with(svc()))
                .andExpect(status().isNoContent());
    }

    @Test
    void operatorConfigIsDeliveredToMinor() throws Exception {
        String op = login("ptoperator1", "operator-pass-1");
        setConfig(op, "{\"dailyLimitMinutes\":40,\"reminderLeadMinutes\":5}").andExpect(status().isOk());
        mvc.perform(get("/api/identity/accounts/pt-s1/playtime-config").with(svc()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.dailyLimitMinutes").value(40))
                .andExpect(jsonPath("$.reminderLeadMinutes").value(5));
        // 更新覆盖
        setConfig(op, "{\"dailyLimitMinutes\":60,\"reminderLeadMinutes\":10}").andExpect(status().isOk());
        mvc.perform(get("/api/identity/accounts/pt-s1/playtime-config").with(svc()))
                .andExpect(jsonPath("$.dailyLimitMinutes").value(60));
    }

    @Test
    void adultAccountGetsNoContent() throws Exception {
        String op = login("ptoperator1", "operator-pass-1");
        setConfig(op, "{\"dailyLimitMinutes\":40,\"reminderLeadMinutes\":5}").andExpect(status().isOk());
        mvc.perform(get("/api/identity/accounts/pt-p1/playtime-config").with(svc()))
                .andExpect(status().isNoContent());
    }

    @Test
    void unknownAccountIsNotFound() throws Exception {
        mvc.perform(get("/api/identity/accounts/nobody/playtime-config").with(svc()))
                .andExpect(status().isNotFound());
    }

    @Test
    void onlyOperatorMaySet() throws Exception {
        String parent = login("ptparent", "correct-horse-1");
        String json = "{\"dailyLimitMinutes\":40,\"reminderLeadMinutes\":5}";
        setConfig(parent, json).andExpect(status().isForbidden());
        setConfig(null, json).andExpect(status().isForbidden());
        setConfig("bad-token", json).andExpect(status().isForbidden());
        mvc.perform(get("/api/identity/accounts/pt-s1/playtime-config").with(svc()))
                .andExpect(status().isNoContent());
    }

    @Test
    void invalidValuesAreRejected() throws Exception {
        String op = login("ptoperator1", "operator-pass-1");
        setConfig(op, "{\"dailyLimitMinutes\":0,\"reminderLeadMinutes\":0}").andExpect(status().isBadRequest());
        setConfig(op, "{\"dailyLimitMinutes\":30,\"reminderLeadMinutes\":30}").andExpect(status().isBadRequest());
        setConfig(op, "{\"dailyLimitMinutes\":30,\"reminderLeadMinutes\":-1}").andExpect(status().isBadRequest());
        mvc.perform(get("/api/identity/accounts/pt-s1/playtime-config").with(svc()))
                .andExpect(status().isNoContent());
    }
}
