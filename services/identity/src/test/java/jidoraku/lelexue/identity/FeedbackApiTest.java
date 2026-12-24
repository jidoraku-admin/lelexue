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

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** S-72-a：纠错评价提交、审核、导出接口（决定 0092）。 */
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

    private String operatorToken;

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
        identity.registerOperator("op-fb", "fboperator1", "operator-pass-1");
        operatorToken = sessions.issue("op-fb", AccountKind.OPERATOR).token();
    }

    private String token(String userId, AccountKind kind) {
        return sessions.issue(userId, kind).token();
    }

    private ResultActions submit(String token, String body) throws Exception {
        var req = post(FB).with(svc()).contentType(MediaType.APPLICATION_JSON).content(body);
        if (token != null) {
            req = req.header(IdentityController.SESSION_HEADER, token);
        }
        return mvc.perform(req);
    }

    /** 带齐依据的纠错；extra 为追加或覆盖的字段（JSON 片段，以逗号开头）。 */
    private static String correction(String targetId, String extra) {
        return "{\"target_kind\":\"video\",\"subject\":\"english\",\"unit\":\"u1\",\"lesson\":\"l3\","
                + "\"target_id\":\"" + targetId + "\",\"position_sec\":12,\"kind\":\"correction\","
                + "\"wrong_target\":\"word-3\",\"wrong_kind\":\"wrong_answer\",\"expected\":\"apple\","
                + "\"category\":\"content_error\",\"scene_id\":\"s1\"" + extra + "}";
    }

    private JsonNode adminList(String query) throws Exception {
        String body = mvc.perform(get(ADMIN + query).with(svc()).header("X-Lelexue-Operator-Token", operatorToken))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
        return JSON.readTree(body).get("items");
    }

    @Test
    void roleIsDecidedByServerNotBody() throws Exception {
        // body 里声称是 teacher 的学生，仍按会话判为 student（多余字段被忽略）
        submit(token("fb-s1", AccountKind.STUDENT), correction("film-a", ",\"submitter_role\":\"teacher\""))
                .andExpect(status().isCreated());
        submit(token("fb-t1", AccountKind.CLASS_OR_INSTITUTION), correction("film-b", ",\"textbook_page\":\"45\""))
                .andExpect(status().isCreated());
        submit(token("fb-p1", AccountKind.PARENT), correction("film-c", "")).andExpect(status().isCreated());
        JsonNode items = adminList("");
        assertEquals(3, items.size());
        for (JsonNode it : items) {
            String film = it.get("target_id").asText();
            String role = it.get("submitter_role").asText();
            assertEquals(switch (film) {
                case "film-a" -> "student";
                case "film-b" -> "teacher";
                default -> "parent";
            }, role);
            assertFalse(it.has("account_id"));
        }
    }

    @Test
    void operatorSessionCannotSubmitAndNoSessionIs401() throws Exception {
        submit(operatorToken, correction("film-a", "")).andExpect(status().isForbidden());
        submit(null, correction("film-a", "")).andExpect(status().isUnauthorized());
    }

    @Test
    void nonOperatorGets403OnAdminEndpoints() throws Exception {
        String student = token("fb-s2", AccountKind.STUDENT);
        mvc.perform(get(ADMIN).with(svc()).header("X-Lelexue-Operator-Token", student)).andExpect(status().isForbidden());
        mvc.perform(get(ADMIN).with(svc())).andExpect(status().isForbidden());
        mvc.perform(get(ADMIN + "/adopted").with(svc()).header("X-Lelexue-Operator-Token", student))
                .andExpect(status().isForbidden());
        mvc.perform(put(ADMIN + "/1/decision").with(svc()).header("X-Lelexue-Operator-Token", student)
                .contentType(MediaType.APPLICATION_JSON).content("{\"decision\":\"rejected\"}"))
                .andExpect(status().isForbidden());
        mvc.perform(put(ADMIN + "/1/done").with(svc()).header("X-Lelexue-Operator-Token", student))
                .andExpect(status().isForbidden());
    }

    @Test
    void duplicateReturns200AndDoesNotAddRow() throws Exception {
        String t = token("fb-s3", AccountKind.STUDENT);
        submit(t, correction("film-a", "")).andExpect(status().isCreated());
        submit(t, correction("film-a", ",\"text\":\"again\"")).andExpect(status().isOk())
                .andExpect(jsonPath("$.duplicate").value(true));
        assertEquals(1, adminList("").size());
        // 位置不同则不算重复
        submit(t, correction("film-b", "")).andExpect(status().isCreated());
        assertEquals(2, adminList("").size());
    }

    @Test
    void dailyLimitIsTenPerAccount() throws Exception {
        String t = token("fb-s4", AccountKind.STUDENT);
        for (int i = 0; i < 10; i++) {
            submit(t, correction("film-" + i, "")).andExpect(status().isCreated());
        }
        submit(t, correction("film-10", "")).andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.error").value("daily_limit"));
        // 其他账号不受影响；重复提交也不报超限
        submit(token("fb-s5", AccountKind.STUDENT), correction("film-0", "")).andExpect(status().isCreated());
        submit(t, correction("film-0", "")).andExpect(status().isOk());
    }

    @Test
    void phoneAndIdNumbersAreRejected() throws Exception {
        String t = token("fb-s6", AccountKind.STUDENT);
        submit(t, correction("film-a", ",\"text\":\"打我电话13812345678\"")).andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("pii_suspected"));
        submit(t, correction("film-a", ",\"text\":\"身份证110101199001011234\"")).andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("pii_suspected"));
        submit(t, correction("film-a", ",\"textbook_page\":\"13812345678\"")).andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("pii_suspected"));
        // 普通数字不误拒
        submit(t, correction("film-a", ",\"text\":\"第 12 页 3 行\"")).andExpect(status().isCreated());
        assertEquals(1, adminList("").size());
    }

    @Test
    void missingEvidenceIs400() throws Exception {
        String s = token("fb-s7", AccountKind.STUDENT);
        String t = token("fb-t7", AccountKind.CLASS_OR_INSTITUTION);
        // 纠错缺错处
        submit(s, correction("a", "").replace("\"wrong_target\":\"word-3\",", "")).andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("evidence_missing"));
        // 纠错缺应该是什么
        submit(s, correction("a", "").replace("\"expected\":\"apple\",", "")).andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("evidence_missing"));
        // 老师选「我不确定」被拒；学生可以
        String unsure = correction("a", "").replace("\"expected\":\"apple\"", "\"expected\":\"unsure\"");
        submit(t, unsure).andExpect(status().isBadRequest()).andExpect(jsonPath("$.error").value("evidence_missing"));
        submit(s, unsure).andExpect(status().isCreated());
        // 评价缺理由、缺位置
        String rating = "{\"target_kind\":\"game\",\"subject\":\"math\",\"kind\":\"rating\",\"rating\":\"bad\","
                + "\"category\":\"not_fun\",\"scene_id\":\"lvl-2\"";
        submit(s, rating + "}").andExpect(status().isBadRequest()).andExpect(jsonPath("$.error").value("evidence_missing"));
        submit(s, rating.replace(",\"scene_id\":\"lvl-2\"", "") + ",\"reasons\":[\"too_hard\"]}")
                .andExpect(status().isBadRequest()).andExpect(jsonPath("$.error").value("evidence_missing"));
        submit(s, rating + ",\"reasons\":[\"too_hard\"],\"recent_ops\":[\"tap:1\",\"tap:2\"]}")
                .andExpect(status().isCreated());
    }

    @Test
    void evidenceCompleteIsComputedByServer() throws Exception {
        String s = token("fb-s8", AccountKind.STUDENT);
        submit(s, correction("full", ",\"evidence_complete\":false")).andExpect(status().isCreated());
        // 缺 wrong_kind：可提交但依据不齐
        submit(s, correction("partial", "").replace("\"wrong_kind\":\"wrong_answer\",", ""))
                .andExpect(status().isCreated());
        for (JsonNode it : adminList("")) {
            assertEquals("full".equals(it.get("target_id").asText()), it.get("evidence_complete").asBoolean());
        }
    }

    @Test
    void listOrdersTeacherContentErrorFirstThenCompleteEvidence() throws Exception {
        String s = token("fb-s9", AccountKind.STUDENT);
        String t = token("fb-t9", AccountKind.CLASS_OR_INSTITUTION);
        submit(s, correction("partial", "").replace("\"wrong_kind\":\"wrong_answer\",", "")).andExpect(status().isCreated());
        submit(s, correction("full", "")).andExpect(status().isCreated());
        submit(t, correction("teacher-err", "")).andExpect(status().isCreated());
        JsonNode items = adminList("");
        assertEquals("teacher-err", items.get(0).get("target_id").asText());
        assertEquals("full", items.get(1).get("target_id").asText());
        assertEquals("partial", items.get(2).get("target_id").asText());
        // 筛选
        assertEquals(1, adminList("?submitter_role=teacher").size());
        assertEquals(0, adminList("?subject=math").size());
        mvc.perform(get(ADMIN + "?status=bogus").with(svc()).header("X-Lelexue-Operator-Token", operatorToken))
                .andExpect(status().isBadRequest());
    }

    @Test
    void unsureIsFlaggedForReviewer() throws Exception {
        submit(token("fb-s10", AccountKind.STUDENT),
                correction("a", "").replace("\"expected\":\"apple\"", "\"expected\":\"unsure\""))
                .andExpect(status().isCreated());
        assertTrue(adminList("").get(0).get("unsure").asBoolean());
    }

    @Test
    void decisionAdoptNeedsNoteAndOwnerThenExportAndDone() throws Exception {
        String t = token("fb-s11", AccountKind.STUDENT);
        long id = JSON.readTree(submit(t, correction("a", "")).andExpect(status().isCreated()).andReturn()
                .getResponse().getContentAsString()).get("id").asLong();
        String path = ADMIN + "/" + id + "/decision";
        // 采用缺改法或归属 → 400
        decide(path, "{\"decision\":\"adopted\",\"owner\":\"english\"}").andExpect(status().isBadRequest());
        decide(path, "{\"decision\":\"adopted\",\"note\":\"改成 apple\"}").andExpect(status().isBadRequest());
        decide(path, "{\"decision\":\"maybe\"}").andExpect(status().isBadRequest());
        decide(ADMIN + "/99999/decision", "{\"decision\":\"rejected\"}").andExpect(status().isNotFound());
        // 未采用的不能标已处理
        mvc.perform(put(ADMIN + "/" + id + "/done").with(svc()).header("X-Lelexue-Operator-Token", operatorToken))
                .andExpect(status().isNotFound());
        decide(path, "{\"decision\":\"adopted\",\"note\":\"改成 apple\",\"owner\":\"english\"}")
                .andExpect(status().isOk());
        JsonNode adopted = JSON.readTree(mvc.perform(get(ADMIN + "/adopted").with(svc())
                        .header("X-Lelexue-Operator-Token", operatorToken))
                .andExpect(status().isOk()).andReturn().getResponse()
                .getContentAsString(java.nio.charset.StandardCharsets.UTF_8)).get("items");
        assertEquals(1, adopted.size());
        assertEquals("english", adopted.get(0).get("owner").asText());
        assertEquals("改成 apple", adopted.get(0).get("adopt_note").asText());
        assertFalse(adopted.get(0).has("account_id"));
        mvc.perform(put(ADMIN + "/" + id + "/done").with(svc()).header("X-Lelexue-Operator-Token", operatorToken))
                .andExpect(status().isOk());
        assertEquals(0, JSON.readTree(mvc.perform(get(ADMIN + "/adopted").with(svc())
                        .header("X-Lelexue-Operator-Token", operatorToken)).andReturn().getResponse()
                .getContentAsString()).get("items").size());
        assertEquals(1, JSON.readTree(mvc.perform(get(ADMIN + "/adopted?status=done").with(svc())
                        .header("X-Lelexue-Operator-Token", operatorToken)).andReturn().getResponse()
                .getContentAsString()).get("items").size());
        // 已处理后不能再改决定
        decide(path, "{\"decision\":\"rejected\"}").andExpect(status().isNotFound());
    }

    private ResultActions decide(String path, String body) throws Exception {
        return mvc.perform(put(path).with(svc()).header("X-Lelexue-Operator-Token", operatorToken)
                .contentType(MediaType.APPLICATION_JSON).content(body));
    }
}
