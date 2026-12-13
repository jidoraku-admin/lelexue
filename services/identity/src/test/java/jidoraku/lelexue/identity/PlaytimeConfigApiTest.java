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

/** S-46-b：时长配置下发接口测试。数值均为测试用，非线上配置；仓库不含默认值。 */
@SpringBootTest(properties = "LELEXUE_SVC_KEY_MATH=test-service-key")
@AutoConfigureMockMvc
class PlaytimeConfigApiTest {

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
                .content("{\"userId\":\"t-p1\"}")).andExpect(status().isCreated());
        mvc.perform(post("/api/identity/parents/t-p1/students").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"studentId\":\"t-s1\",\"loginName\":\"playstu1\"}")).andExpect(status().isCreated());
    }

    private void configure(String body) throws Exception {
        mvc.perform(put("/api/identity/admin/playtime-config").with(svc())
                .contentType(MediaType.APPLICATION_JSON).content(body)).andExpect(status().isOk());
    }

    @Test
    void notConfiguredReturnsNoContent() throws Exception {
        mvc.perform(get("/api/identity/accounts/t-s1/playtime-config").with(svc()))
                .andExpect(status().isNoContent());
    }

    @Test
    void minorStudentGetsConfiguredValues() throws Exception {
        configure("{\"dailyLimitMinutes\":10,\"reminderLeadMinutes\":2}");
        mvc.perform(get("/api/identity/accounts/t-s1/playtime-config").with(svc()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.dailyLimitMinutes").value(10))
                .andExpect(jsonPath("$.reminderLeadMinutes").value(2));
        configure("{\"dailyLimitMinutes\":20,\"reminderLeadMinutes\":5}");
        mvc.perform(get("/api/identity/accounts/t-s1/playtime-config").with(svc()))
                .andExpect(jsonPath("$.dailyLimitMinutes").value(20))
                .andExpect(jsonPath("$.reminderLeadMinutes").value(5));
    }

    @Test
    void adultAccountGetsNoConfig() throws Exception {
        configure("{\"dailyLimitMinutes\":10,\"reminderLeadMinutes\":2}");
        mvc.perform(get("/api/identity/accounts/t-p1/playtime-config").with(svc()))
                .andExpect(status().isNoContent());
        mvc.perform(put("/api/identity/parents/t-p1/students/t-s1/profile").with(svc())
                .contentType(MediaType.APPLICATION_JSON).content("{\"birthYear\":1990}"))
                .andExpect(status().isOk());
        mvc.perform(get("/api/identity/accounts/t-s1/playtime-config").with(svc()))
                .andExpect(status().isNoContent());
    }

    @Test
    void unknownAccountIs404AndInvalidValuesAre400() throws Exception {
        mvc.perform(get("/api/identity/accounts/nobody/playtime-config").with(svc()))
                .andExpect(status().isNotFound());
        for (String bad : new String[] {
                "{\"dailyLimitMinutes\":0,\"reminderLeadMinutes\":0}",
                "{\"dailyLimitMinutes\":10,\"reminderLeadMinutes\":10}",
                "{\"dailyLimitMinutes\":10,\"reminderLeadMinutes\":-1}"}) {
            mvc.perform(put("/api/identity/admin/playtime-config").with(svc())
                    .contentType(MediaType.APPLICATION_JSON).content(bad))
                    .andExpect(status().isBadRequest());
        }
    }
}
