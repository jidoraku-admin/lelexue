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

/** S-15-g：监护人同意记录接口测试（二次确认口令、白名单事项、只追加、失败锁定）。 */
@SpringBootTest(properties = "LELEXUE_SVC_KEY_MATH=test-service-key")
@AutoConfigureMockMvc
class GuardianConsentApiTest {

    private static final String PASSWORD = "parent-pass-123";
    /** 锁定状态在内存中跨测试共享，每个测试用不同登录名。 */
    private static final java.util.concurrent.atomic.AtomicInteger SEQ = new java.util.concurrent.atomic.AtomicInteger();
    private static final String BASE = "/api/identity/parents/g-p1/students/g-s1/consent";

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

    private static String body(String purpose, boolean granted, String password) {
        return "{\"purpose\":\"" + purpose + "\",\"granted\":" + granted + ",\"password\":\"" + password + "\"}";
    }

    @BeforeEach
    void setUp() throws Exception {
        flyway.clean();
        flyway.migrate();
        mvc.perform(post("/api/identity/parents").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"userId\":\"g-p1\"}")).andExpect(status().isCreated());
        mvc.perform(post("/api/identity/parents/g-p1/credential").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"loginName\":\"guardp" + SEQ.incrementAndGet() + "\",\"password\":\"" + PASSWORD + "\"}")).andExpect(status().isOk());
        mvc.perform(post("/api/identity/parents/g-p1/students").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"studentId\":\"g-s1\",\"loginName\":\"guardstu1\"}")).andExpect(status().isCreated());
    }

    @Test
    void grantThenWithdrawIsAppendOnlyNewestFirst() throws Exception {
        mvc.perform(post(BASE).with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content(body("personal-info", true, PASSWORD))).andExpect(status().isCreated());
        mvc.perform(post(BASE).with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content(body("personal-info", false, PASSWORD))).andExpect(status().isCreated());
        mvc.perform(get(BASE).with(svc()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.records.length()").value(2))
                .andExpect(jsonPath("$.records[0].granted").value(false))
                .andExpect(jsonPath("$.records[1].granted").value(true));
    }

    @Test
    void recordsCarryTextVersionDefaultingToV0() throws Exception {
        mvc.perform(post(BASE).with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content(body("personal-info", true, PASSWORD))).andExpect(status().isCreated())
                .andExpect(jsonPath("$.textVersion").value("v0"));
        mvc.perform(post(BASE).with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"purpose\":\"personal-info\",\"granted\":false,\"password\":\"" + PASSWORD
                        + "\",\"textVersion\":\"v0.2\"}")).andExpect(status().isCreated());
        mvc.perform(get(BASE).with(svc()))
                .andExpect(jsonPath("$.records[0].textVersion").value("v0.2"))
                .andExpect(jsonPath("$.records[1].textVersion").value("v0"));
    }

    @Test
    void malformedTextVersionIs400() throws Exception {
        mvc.perform(post(BASE).with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"purpose\":\"push\",\"granted\":true,\"password\":\"" + PASSWORD
                        + "\",\"textVersion\":\"<script>\"}")).andExpect(status().isBadRequest());
        mvc.perform(get(BASE).with(svc())).andExpect(jsonPath("$.records.length()").value(0));
    }

    @Test
    void wrongPasswordIs401AndRecordsNothing() throws Exception {
        mvc.perform(post(BASE).with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content(body("push", true, "wrong-password-9")))
                .andExpect(status().isUnauthorized());
        mvc.perform(get(BASE).with(svc())).andExpect(jsonPath("$.records.length()").value(0));
    }

    @Test
    void repeatedWrongPasswordLocksAccount() throws Exception {
        for (int i = 0; i < 6; i++) {
            mvc.perform(post(BASE).with(svc()).contentType(MediaType.APPLICATION_JSON)
                    .content(body("push", true, "wrong-password-9")));
        }
        mvc.perform(post(BASE).with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content(body("push", true, PASSWORD)))
                .andExpect(status().isLocked());
    }

    @Test
    void unknownPurposeIs400() throws Exception {
        mvc.perform(post(BASE).with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content(body("marketing", true, PASSWORD)))
                .andExpect(status().isBadRequest());
    }

    @Test
    void otherParentCannotRecordOrList() throws Exception {
        mvc.perform(post("/api/identity/parents").with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"userId\":\"g-p2\"}")).andExpect(status().isCreated());
        mvc.perform(post("/api/identity/parents/g-p2/students/g-s1/consent").with(svc())
                .contentType(MediaType.APPLICATION_JSON).content(body("push", true, PASSWORD)))
                .andExpect(status().isNotFound());
        mvc.perform(get("/api/identity/parents/g-p2/students/g-s1/consent").with(svc()))
                .andExpect(status().isNotFound());
    }

    /** S-74-d：撤回后 consent-check 返回 403 consent_withdrawn；重新同意后恢复；无记录不拦；两事项互不影响。 */
    @Test
    void consentCheckRejectsAfterWithdrawal() throws Exception {
        String check = "/api/identity/students/g-s1/consent-check";
        mvc.perform(get(check).with(svc()).param("purpose", "personal-info")).andExpect(status().isOk());
        mvc.perform(post(BASE).with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content(body("personal-info", true, PASSWORD))).andExpect(status().isCreated());
        mvc.perform(get(check).with(svc()).param("purpose", "personal-info")).andExpect(status().isOk());
        mvc.perform(post(BASE).with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content(body("personal-info", false, PASSWORD))).andExpect(status().isCreated());
        mvc.perform(get(check).with(svc()).param("purpose", "personal-info"))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error").value("consent_withdrawn"));
        mvc.perform(get(check).with(svc()).param("purpose", "push")).andExpect(status().isOk());
        mvc.perform(post(BASE).with(svc()).contentType(MediaType.APPLICATION_JSON)
                .content(body("personal-info", true, PASSWORD))).andExpect(status().isCreated());
        mvc.perform(get(check).with(svc()).param("purpose", "personal-info")).andExpect(status().isOk());
        mvc.perform(get(check).with(svc()).param("purpose", "bogus")).andExpect(status().isBadRequest());
    }

    @Test
    void missingServiceKeyIsRejected() throws Exception {
        mvc.perform(get(BASE)).andExpect(status().is4xxClientError());
    }
}
