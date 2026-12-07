package jidoraku.lelexue.identity;

import com.fasterxml.jackson.databind.JsonNode;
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

import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.Statement;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** 运营人工重置家长口令（identity.md §9.8，S-16-b）。 */
@SpringBootTest(properties = "LELEXUE_SVC_KEY_MATH=test-service-key")
@AutoConfigureMockMvc
class ParentPasswordResetApiTest {

    private static final String OLD_PASSWORD = "correct-horse-1";
    private static final String NEW_PASSWORD = "brand-new-pass-9";
    private static final String RESET = "/api/identity/admin/parents/rp-p1/password-reset";
    private static final String TWO = "{\"ticketId\":\"T-1\",\"verifiedItems\":[\"loginName\",\"createdDate\"]}";

    @Autowired
    private MockMvc mvc;
    @Autowired
    private Flyway flyway;
    @Autowired
    private javax.sql.DataSource dataSource;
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
                .content("{\"userId\":\"rp-p1\"}")).andExpect(status().isCreated());
        mvc.perform(post("/api/identity/parents/rp-p1/credential").with(svc())
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"loginName\":\"resetparent\",\"password\":\"" + OLD_PASSWORD + "\"}"))
                .andExpect(status().isOk());
        identity.registerOperator("op-1", "operator01", "operator-pass-1");
    }

    private String login(String name, String password, String type) throws Exception {
        String typePart = type == null ? "" : "\"type\":\"" + type + "\",";
        String body = mvc.perform(post("/api/identity/login").with(svc()).contentType(MediaType.APPLICATION_JSON)
                        .content("{" + typePart + "\"loginName\":\"" + name + "\",\"password\":\"" + password + "\"}"))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
        return new ObjectMapper().readTree(body).get("sessionToken").asText();
    }

    private ResultActions reset(String operatorToken, String json) throws Exception {
        var req = post(RESET).with(svc()).contentType(MediaType.APPLICATION_JSON).content(json);
        if (operatorToken != null) {
            req = req.header("X-Lelexue-Operator-Token", operatorToken);
        }
        return mvc.perform(req);
    }

    private String resetOk(String operatorToken) throws Exception {
        String body = reset(operatorToken, TWO).andExpect(status().isOk())
                .andExpect(jsonPath("$.temporaryPassword").isNotEmpty())
                .andReturn().getResponse().getContentAsString();
        JsonNode n = new ObjectMapper().readTree(body);
        return n.get("temporaryPassword").asText();
    }

    private int auditCount(String result) throws Exception {
        try (Connection c = dataSource.getConnection(); Statement st = c.createStatement();
             ResultSet rs = st.executeQuery(
                     "SELECT COUNT(*) FROM identity_password_reset_audit WHERE result = '" + result + "'")) {
            rs.next();
            return rs.getInt(1);
        }
    }

    @Test
    void parentAndStudentSessionsAreForbidden() throws Exception {
        String parentToken = login("resetparent", OLD_PASSWORD, "parent");
        reset(parentToken, TWO).andExpect(status().isForbidden()).andExpect(jsonPath("$.error").value("forbidden"));
        reset(null, TWO).andExpect(status().isForbidden());
        reset("not-a-token", TWO).andExpect(status().isForbidden());
        assertEquals(1, auditCount("forbidden"));
        // 旧口令未受影响
        login("resetparent", OLD_PASSWORD, "parent");
    }

    @Test
    void fewerThanTwoVerifiedItemsRejected() throws Exception {
        String op = login("operator01", "operator-pass-1", null);
        reset(op, "{\"ticketId\":\"T-1\",\"verifiedItems\":[\"loginName\"]}")
                .andExpect(status().isBadRequest()).andExpect(jsonPath("$.error").value("verification_insufficient"));
        // 重复项与未知项不算数
        reset(op, "{\"ticketId\":\"T-1\",\"verifiedItems\":[\"loginName\",\"loginName\",\"phone\"]}")
                .andExpect(status().isBadRequest()).andExpect(jsonPath("$.error").value("verification_insufficient"));
        assertEquals(2, auditCount("verification_insufficient"));
        login("resetparent", OLD_PASSWORD, "parent");
    }

    @Test
    void resetInvalidatesOldPasswordSessionsAndLock() throws Exception {
        String oldSession = login("resetparent", OLD_PASSWORD, "parent");
        for (int i = 0; i < 5; i++) {
            mvc.perform(post("/api/identity/login").with(svc()).contentType(MediaType.APPLICATION_JSON)
                    .content("{\"type\":\"parent\",\"loginName\":\"resetparent\",\"password\":\"wrong-pass-123\"}"));
        }
        mvc.perform(post("/api/identity/login").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"type\":\"parent\",\"loginName\":\"resetparent\",\"password\":\"" + OLD_PASSWORD + "\"}"))
                .andExpect(status().isLocked());

        String op = login("operator01", "operator-pass-1", null);
        String temp = resetOk(op);
        assertEquals(12, temp.length());

        mvc.perform(post("/api/identity/sessions/refresh").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"sessionToken\":\"" + oldSession + "\"}")).andExpect(status().isUnauthorized());
        mvc.perform(post("/api/identity/login").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"type\":\"parent\",\"loginName\":\"resetparent\",\"password\":\"" + OLD_PASSWORD + "\"}"))
                .andExpect(status().isUnauthorized());
        // 锁定已解除，临时口令可登录，且提示必须改口令
        mvc.perform(post("/api/identity/login").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"type\":\"parent\",\"loginName\":\"resetparent\",\"password\":\"" + temp + "\"}"))
                .andExpect(status().isOk()).andExpect(jsonPath("$.mustChangePassword").value(true));
    }

    @Test
    void temporaryPasswordMustBeChangedBeforeOtherCalls() throws Exception {
        String op = login("operator01", "operator-pass-1", null);
        String temp = resetOk(op);
        String session = login("resetparent", temp, "parent");

        mvc.perform(post("/api/identity/parents/rp-p1/students").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"studentId\":\"rp-s1\",\"loginName\":\"rpstudent1\",\"password\":\"student-pass-1\"}"))
                .andExpect(status().isForbidden()).andExpect(jsonPath("$.error").value("password_change_required"));

        mvc.perform(post("/api/identity/accounts/rp-p1/password").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"oldPassword\":\"" + temp + "\",\"newPassword\":\"" + NEW_PASSWORD
                        + "\",\"keepSessionToken\":\"" + session + "\"}")).andExpect(status().isOk());

        mvc.perform(post("/api/identity/parents/rp-p1/students").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"studentId\":\"rp-s1\",\"loginName\":\"rpstudent1\",\"password\":\"student-pass-1\"}"))
                .andExpect(status().isCreated());
        mvc.perform(post("/api/identity/login").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"type\":\"parent\",\"loginName\":\"resetparent\",\"password\":\"" + NEW_PASSWORD + "\"}"))
                .andExpect(status().isOk()).andExpect(jsonPath("$.mustChangePassword").value(false));
    }

    @Test
    void rateLimitedAfterThreeResetsInADay() throws Exception {
        String op = login("operator01", "operator-pass-1", null);
        resetOk(op);
        resetOk(op);
        resetOk(op);
        reset(op, TWO).andExpect(status().isTooManyRequests()).andExpect(jsonPath("$.error").value("reset_rate_limited"));
        assertEquals(3, auditCount("ok"));
        assertEquals(1, auditCount("reset_rate_limited"));
    }

    @Test
    void auditNeverContainsPasswords() throws Exception {
        String op = login("operator01", "operator-pass-1", null);
        String temp = resetOk(op);
        try (Connection c = dataSource.getConnection(); Statement st = c.createStatement();
             ResultSet rs = st.executeQuery("SELECT * FROM identity_password_reset_audit")) {
            int cols = rs.getMetaData().getColumnCount();
            for (int i = 1; i <= cols; i++) {
                assertFalse(rs.getMetaData().getColumnName(i).toLowerCase().contains("password"));
            }
            assertTrue(rs.next());
            StringBuilder row = new StringBuilder();
            for (int i = 1; i <= cols; i++) {
                row.append(rs.getString(i)).append('|');
            }
            assertFalse(row.toString().contains(temp));
            assertEquals("op-1", rs.getString("operator_id"));
            assertEquals("rp-p1", rs.getString("target_parent_id"));
            assertEquals("T-1", rs.getString("ticket_id"));
            assertEquals("loginName,createdDate", rs.getString("verified_items"));
            assertEquals("ok", rs.getString("result"));
        }
    }
}
