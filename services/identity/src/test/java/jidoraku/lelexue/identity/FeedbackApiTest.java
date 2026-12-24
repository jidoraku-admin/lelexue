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
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import javax.sql.DataSource;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** S-72-a：纠错评价入口接口（限频、去重、拒收、403、身份判定、依据缺失）。 */
@SpringBootTest(properties = "LELEXUE_SVC_KEY_MATH=test-service-key")
@AutoConfigureMockMvc
class FeedbackApiTest {

    private static final String FB = "/api/identity/feedback";
    private static final String ADMIN = "/api/identity/admin/feedback";
    private static final ObjectMapper JSON = new ObjectMapper();

    @Autowired private MockMvc mvc;
    @Autowired private Flyway flyway;
    @Autowired private IdentityService identity;
    @Autowired private SessionService sessions;
    @Autowired private FeedbackService feedback;
    @Autowired private DataSource dataSource;

    private String studentToken;
    private String parentToken;
    private String teacherToken;
    private String operatorToken;

    private static MockHttpServletRequestBuilder svc(MockHttpServletRequestBuilder b) {
        return b.header("X-Lelexue-Caller", "math").header("X-Lelexue-Service-Name", "math")
                .header("X-Lelexue-Service-Key", "test-service-key");
    }

    @BeforeEach
    void setUp() throws Exception {
        flyway.clean();
        flyway.migrate();
        mvc.perform(svc(post("/api/identity/parents")).contentType(MediaType.APPLICATION_JSON)
                .content("{\"userId\":\"fb-p1\"}")).andExpect(status().isCreated());
        mvc.perform(svc(post("/api/identity/parents/fb-p1/students")).contentType(MediaType.APPLICATION_JSON)
                .content("{\"studentId\":\"fb-s1\",\"loginName\":\"fbstudent1\"}")).andExpect(status().isCreated());
        identity.setStage("fb-s1", "primary");
        studentToken = sessions.issue("fb-s1", AccountKind.STUDENT).token();
        parentToken = sessions.issue("fb-p1", AccountKind.PARENT).token();
        teacherToken = sessions.issue("fb-t1", AccountKind.CLASS_OR_INSTITUTION).token();
        identity.registerOperator("op-fb", "fboperator1", "operator-pass-1");
        operatorToken = sessions.issue("op-fb", AccountKind.OPERATOR).token();
    }

    private static String correction(String position, String expected) {
        return "{\"targetKind\":\"video\",\"subject\":\"english\",\"unit\":\"U1\",\"lesson\":\"L3\",\"targetId\":\"film-u1\","
                + position + ",\"kind\":\"correction\",\"wrongTarget\":\"word-3\",\"wrongKind\":\"wrong_answer\","
                + "\"expected\":\"" + expected + "\",\"category\":\"content_error\"}";
    }

    private ResultActions submit(String token, String body) throws Exception {
        var req = svc(post(FB)).contentType(MediaType.APPLICATION_JSON).content(body);
        if (token != null) {
            req = req.header(IdentityController.SESSION_HEADER, token);
        }
        return mvc.perform(req);
    }

    private ResultActions adminGet(String token, String path) throws Exception {
        var req = svc(get(path));
        if (token != null) {
            req = req.header("X-Lelexue-Operator-Token", token);
        }
        return mvc.perform(req);
    }

    private ResultActions adminPut(String token, String path, String body) throws Exception {
        var req = svc(put(path)).contentType(MediaType.APPLICATION_JSON).content(body);
        if (token != null) {
            req = req.header("X-Lelexue-Operator-Token", token);
        }
        return mvc.perform(req);
    }

    private long id(ResultActions a) throws Exception {
        JsonNode n = JSON.readTree(a.andReturn().getResponse().getContentAsString());
        return n.get("id").asLong();
    }

    @Test
    void studentSubmitsAndRoleIsDecidedByServer() throws Exception {
        // 请求体里即使塞了身份字段也被忽略：身份只按会话账号类型判定。
        String body = correction("\"positionSec\":42,\"sceneId\":\"scene-7\"", "apple")
                .replace("{", "{\"submitterRole\":\"teacher\",");
        long sid = id(submit(studentToken, body).andExpect(status().isCreated()));
        adminGet(operatorToken, ADMIN).andExpect(status().isOk())
                .andExpect(jsonPath("$.items[0].id").value(sid))
                .andExpect(jsonPath("$.items[0].submitterRole").value("student"))
                .andExpect(jsonPath("$.items[0].ageBand").value("小学"))
                .andExpect(jsonPath("$.items[0].evidenceComplete").value(true));
    }

    @Test
    void parentAndTeacherRolesAreJudgedFromSession() throws Exception {
        submit(parentToken, correction("\"positionSec\":10", "pear")).andExpect(status().isCreated());
        submit(teacherToken, correction("\"positionSec\":20", "plum").replace("\"kind\"", "\"textbookPage\":\"12\",\"kind\"")
        ).andExpect(status().isCreated());
        adminGet(operatorToken, ADMIN + "?submitter_role=teacher").andExpect(status().isOk())
                .andExpect(jsonPath("$.total").value(1))
                .andExpect(jsonPath("$.items[0].submitterRole").value("teacher"))
                .andExpect(jsonPath("$.items[0].textbookPage").value("12"));
        adminGet(operatorToken, ADMIN + "?submitter_role=parent").andExpect(jsonPath("$.total").value(1));
    }

    @Test
    void submitNeedsValidSessionAndOperatorCannotSubmit() throws Exception {
        String body = correction("\"positionSec\":1", "a");
        submit(null, body).andExpect(status().isUnauthorized());
        submit("bogus-token", body).andExpect(status().isUnauthorized());
        submit(operatorToken, body).andExpect(status().isForbidden());
    }

    @Test
    void studentCanBeUnsureButTeacherCannot() throws Exception {
        submit(studentToken, correction("\"positionSec\":5", "unsure")).andExpect(status().isCreated());
        adminGet(operatorToken, ADMIN).andExpect(jsonPath("$.items[0].expectedUnsure").value(true))
                .andExpect(jsonPath("$.items[0].expected").doesNotExist());
        submit(teacherToken, correction("\"positionSec\":5", "unsure")).andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("evidence_missing"));
    }

    @Test
    void correctionWithoutEvidenceIsRejected() throws Exception {
        String noTarget = correction("\"positionSec\":5", "a").replace("\"wrongTarget\":\"word-3\",", "");
        submit(studentToken, noTarget).andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("evidence_missing"));
        String noExpected = correction("\"positionSec\":5", "a").replace("\"expected\":\"a\",", "");
        submit(studentToken, noExpected).andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("evidence_missing"));
    }

    @Test
    void correctionWithoutPositionOrKindIsKeptButNotComplete() throws Exception {
        submit(studentToken, correction("\"sceneId\":null", "a")).andExpect(status().isCreated());
        adminGet(operatorToken, ADMIN).andExpect(jsonPath("$.items[0].evidenceComplete").value(false));
    }

    @Test
    void ratingNeedsReasonsAndPosition() throws Exception {
        String base = "{\"targetKind\":\"game\",\"subject\":\"math\",\"targetId\":\"g-add\",\"kind\":\"rating\","
                + "\"rating\":\"bad\",%s}";
        submit(studentToken, base.formatted("\"sceneId\":\"q-3\"")).andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("evidence_missing"));
        submit(studentToken, base.formatted("\"reasons\":[\"too_hard\"]")).andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("evidence_missing"));
        long rid = id(submit(studentToken, base.formatted(
                "\"reasons\":[\"too_hard\"],\"sceneId\":\"q-3\",\"recentOps\":[{\"type\":\"tap\",\"option\":\"2\"}]"))
                .andExpect(status().isCreated()));
        adminGet(operatorToken, ADMIN).andExpect(jsonPath("$.items[0].id").value(rid))
                .andExpect(jsonPath("$.items[0].reasons[0]").value("too_hard"))
                .andExpect(jsonPath("$.items[0].evidenceComplete").value(true));
    }

    @Test
    void personalInformationIsRejected() throws Exception {
        String phone = correction("\"positionSec\":5", "a").replace("}", ",\"text\":\"call 13812345678\"}");
        submit(studentToken, phone).andExpect(status().isBadRequest()).andExpect(jsonPath("$.error").value("pii_suspected"));
        String spaced = correction("\"positionSec\":5", "a").replace("}", ",\"text\":\"138 1234-5678\"}");
        submit(studentToken, spaced).andExpect(status().isBadRequest()).andExpect(jsonPath("$.error").value("pii_suspected"));
        String idNo = correction("\"positionSec\":5", "a").replace("}", ",\"text\":\"11010519491231002X\"}");
        submit(studentToken, idNo).andExpect(status().isBadRequest()).andExpect(jsonPath("$.error").value("pii_suspected"));
        String longText = correction("\"positionSec\":5", "a").replace("}", ",\"text\":\"" + "字".repeat(201) + "\"}");
        submit(studentToken, longText).andExpect(status().isBadRequest());
        assertFalse(FeedbackService.looksLikePii("第 12 页，第 3 题"));
    }

    @Test
    void sameAccountSamePositionSameCategoryIsDeduplicated() throws Exception {
        String body = correction("\"positionSec\":42", "apple");
        long first = id(submit(studentToken, body).andExpect(status().isCreated()));
        long again = id(submit(studentToken, body).andExpect(status().isOk()));
        assertEquals(first, again);
        submit(parentToken, body).andExpect(status().isCreated());
        submit(studentToken, correction("\"positionSec\":43", "apple")).andExpect(status().isCreated());
        adminGet(operatorToken, ADMIN).andExpect(jsonPath("$.total").value(3));
    }

    @Test
    void dailyLimitIsTenPerAccount() throws Exception {
        for (int i = 0; i < 10; i++) {
            submit(studentToken, correction("\"positionSec\":" + i, "a")).andExpect(status().isCreated());
        }
        submit(studentToken, correction("\"positionSec\":99", "a")).andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.error").value("rate_limited"));
        // 重复提交不占额度，也不报超限；其他账号不受影响。
        submit(studentToken, correction("\"positionSec\":3", "a")).andExpect(status().isOk());
        submit(parentToken, correction("\"positionSec\":99", "a")).andExpect(status().isCreated());
    }

    @Test
    void adminEndpointsRequireOperator() throws Exception {
        adminGet(null, ADMIN).andExpect(status().isForbidden());
        adminGet("bogus", ADMIN).andExpect(status().isForbidden());
        adminGet(studentToken, ADMIN).andExpect(status().isForbidden());
        adminGet(parentToken, ADMIN + "/adopted").andExpect(status().isForbidden());
        adminPut(teacherToken, ADMIN + "/1/decision", "{\"decision\":\"rejected\"}").andExpect(status().isForbidden());
        adminPut(studentToken, ADMIN + "/1/done", "{}").andExpect(status().isForbidden());
    }

    @Test
    void adminViewHasNoAccountAndTeacherContentErrorComesFirst() throws Exception {
        submit(studentToken, correction("\"positionSec\":1", "a")).andExpect(status().isCreated());
        long teacherId = id(submit(teacherToken, correction("\"positionSec\":2", "b")).andExpect(status().isCreated()));
        submit(parentToken, correction("\"sceneId\":null", "c")).andExpect(status().isCreated());
        String raw = adminGet(operatorToken, ADMIN).andExpect(status().isOk())
                .andExpect(jsonPath("$.items[0].id").value(teacherId))
                .andReturn().getResponse().getContentAsString();
        assertFalse(raw.contains("fb-s1") || raw.contains("fb-p1") || raw.contains("fb-t1"), "审核接口不得返回账号");
        assertFalse(raw.toLowerCase().contains("account"), "审核接口不得带 account 字段");
        JsonNode items = JSON.readTree(raw).get("items");
        assertTrue(items.get(1).get("evidenceComplete").asBoolean(), "依据齐全排在不齐全前");
        assertFalse(items.get(2).get("evidenceComplete").asBoolean());
        adminGet(operatorToken, ADMIN + "?subject=math").andExpect(jsonPath("$.total").value(0));
        adminGet(operatorToken, ADMIN + "?category=bogus").andExpect(status().isBadRequest());
    }

    @Test
    void decisionFlowAdoptedThenDoneAndExportList() throws Exception {
        long fid = id(submit(studentToken, correction("\"positionSec\":8", "a")).andExpect(status().isCreated()));
        String dec = ADMIN + "/" + fid + "/decision";
        adminPut(operatorToken, dec, "{\"decision\":\"adopted\"}").andExpect(status().isBadRequest());
        adminPut(operatorToken, dec, "{\"decision\":\"adopted\",\"note\":\"改为 apple\",\"owner\":\"nowhere\"}")
                .andExpect(status().isBadRequest());
        adminPut(operatorToken, dec, "{\"decision\":\"bogus\"}").andExpect(status().isBadRequest());
        adminPut(operatorToken, ADMIN + "/9999/decision", "{\"decision\":\"rejected\"}").andExpect(status().isNotFound());
        adminPut(operatorToken, dec, "{\"decision\":\"adopted\",\"note\":\"改为 apple\",\"owner\":\"english\"}")
                .andExpect(status().isOk());
        adminGet(operatorToken, ADMIN + "/adopted?status=adopted").andExpect(status().isOk())
                .andExpect(jsonPath("$.items[0].id").value(fid))
                .andExpect(jsonPath("$.items[0].owner").value("english"))
                .andExpect(jsonPath("$.items[0].adoptNote").value("改为 apple"));
        adminPut(operatorToken, ADMIN + "/" + fid + "/done", "{}").andExpect(status().isOk());
        adminGet(operatorToken, ADMIN + "/adopted").andExpect(jsonPath("$.items.length()").value(0));
        adminGet(operatorToken, ADMIN + "/adopted?status=adopted,done").andExpect(jsonPath("$.items[0].status").value("done"));
        adminPut(operatorToken, dec, "{\"decision\":\"rejected\"}").andExpect(status().isBadRequest());
        adminPut(operatorToken, ADMIN + "/" + fid + "/done", "{}").andExpect(status().isBadRequest());
        adminGet(operatorToken, ADMIN + "/adopted?status=new").andExpect(status().isBadRequest());
    }

    @Test
    void rejectedAndDuplicateAreRemovedAfter90Days() throws Exception {
        long a = id(submit(studentToken, correction("\"positionSec\":1", "a")).andExpect(status().isCreated()));
        long b = id(submit(studentToken, correction("\"positionSec\":2", "a")).andExpect(status().isCreated()));
        adminPut(operatorToken, ADMIN + "/" + a + "/decision", "{\"decision\":\"rejected\"}").andExpect(status().isOk());
        adminPut(operatorToken, ADMIN + "/" + b + "/decision", "{\"decision\":\"duplicate\"}").andExpect(status().isOk());
        assertEquals(0, feedback.purgeResolved());
        new JdbcTemplate(dataSource).update(
                "UPDATE identity_feedback SET reviewed_at = TIMESTAMPADD(DAY, -91, CURRENT_TIMESTAMP(3)) WHERE id = ?", a);
        assertEquals(1, feedback.purgeResolved());
        adminGet(operatorToken, ADMIN).andExpect(jsonPath("$.total").value(1));
    }
}
