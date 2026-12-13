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
import org.springframework.test.web.servlet.request.RequestPostProcessor;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** S-46-b：防沉迷时长配置下发接口。数值只来自后台配置，测试里的数值仅为测试数据。 */
@SpringBootTest(properties = "LELEXUE_SVC_KEY_MATH=test-service-key")
@AutoConfigureMockMvc
class PlaytimeConfigApiTest {

    private static final String PUT = "/api/identity/admin/playtime-config";

    @Autowired
    private MockMvc mvc;
    @Autowired
    private Flyway flyway;
    @Autowired
    private IdentityService identity;

    private static RequestPostProcessor svc() {
        return request -> {
            request.addHeader("X-Lelexue-Caller", "math");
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
        identity.registerOperator("pt-op", "ptoperator", "operator-pass-1");
    }

    private String login(String name, String password, String type) throws Exception {
        String typePart = type == null ? "" : "\"type\":\"" + type + "\",";
        String body = mvc.perform(post("/api/identity/login").with(svc()).contentType(MediaType.APPLICATION_JSON)
                        .content("{" + typePart + "\"loginName\":\"" + name + "\",\"password\":\""
                                + password + "\"}"))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
        return new ObjectMapper().readTree(body).get("sessionToken").asText();
    }

    private void configure(String token, String json) throws Exception {
        mvc.perform(put(PUT).with(svc()).header("X-Lelexue-Operator-Token", token)
                .contentType(MediaType.APPLICATION_JSON).content(json)).andExpect(status().isOk());
    }

    @Test
    void unconfiguredReturnsNoContentAndNoDefaultIsShipped() throws Exception {
        mvc.perform(get("/api/identity/accounts/pt-s1/playtime-config").with(svc()))
                .andExpect(status().isNoContent());
    }

    @Test
    void operatorConfiguresAndMinorStudentReceivesIt() throws Exception {
        String op = login("ptoperator", "operator-pass-1", null);
        configure(op, "{\"dailyLimitMinutes\":40,\"reminderLeadMinutes\":5}");
        mvc.perform(get("/api/identity/accounts/pt-s1/playtime-config").with(svc()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.dailyLimitMinutes").value(40))
                .andExpect(jsonPath("$.reminderLeadMinutes").value(5));
        // 再次配置覆盖旧值
        configure(op, "{\"dailyLimitMinutes\":60,\"reminderLeadMinutes\":10}");
        mvc.perform(get("/api/identity/accounts/pt-s1/playtime-config").with(svc()))
                .andExpect(jsonPath("$.dailyLimitMinutes").value(60));
    }

    @Test
    void adultAccountsGetNoLimit() throws Exception {
        String op = login("ptoperator", "operator-pass-1", null);
        configure(op, "{\"dailyLimitMinutes\":40,\"reminderLeadMinutes\":5}");
        mvc.perform(get("/api/identity/accounts/pt-p1/playtime-config").with(svc()))
                .andExpect(status().isNoContent());
        // 出生年份很早的学生视为成年，不受限
        mvc.perform(put("/api/identity/parents/pt-p1/students/pt-s1/profile").with(svc())
                .contentType(MediaType.APPLICATION_JSON).content("{\"birthYear\":1990}")).andExpect(status().isOk());
        mvc.perform(get("/api/identity/accounts/pt-s1/playtime-config").with(svc()))
                .andExpect(status().isNoContent());
    }

    @Test
    void unknownAccountIsNotFound() throws Exception {
        mvc.perform(get("/api/identity/accounts/nobody/playtime-config").with(svc()))
                .andExpect(status().isNotFound());
    }

    @Test
    void invalidValuesAreRejected() throws Exception {
        String op = login("ptoperator", "operator-pass-1", null);
        for (String bad : new String[] {
                "{\"dailyLimitMinutes\":0,\"reminderLeadMinutes\":0}",
                "{\"dailyLimitMinutes\":30,\"reminderLeadMinutes\":30}",
                "{\"dailyLimitMinutes\":30,\"reminderLeadMinutes\":-1}"}) {
            mvc.perform(put(PUT).with(svc()).header("X-Lelexue-Operator-Token", op)
                    .contentType(MediaType.APPLICATION_JSON).content(bad)).andExpect(status().isBadRequest());
        }
        mvc.perform(get("/api/identity/accounts/pt-s1/playtime-config").with(svc()))
                .andExpect(status().isNoContent());
    }

    @Test
    void onlyOperatorCanConfigure() throws Exception {
        String json = "{\"dailyLimitMinutes\":40,\"reminderLeadMinutes\":5}";
        String parent = login("ptparent", "correct-horse-1", "parent");
        mvc.perform(put(PUT).with(svc()).header("X-Lelexue-Operator-Token", parent)
                .contentType(MediaType.APPLICATION_JSON).content(json)).andExpect(status().isForbidden());
        mvc.perform(put(PUT).with(svc()).contentType(MediaType.APPLICATION_JSON).content(json))
                .andExpect(status().isForbidden());
        mvc.perform(get("/api/identity/accounts/pt-s1/playtime-config").with(svc()))
                .andExpect(status().isNoContent());
    }
}
