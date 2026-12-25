package jidoraku.lelexue.identity;

import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** S-74-c：账号数据导出（范围对照 data-inventory.md 第 1 节 identity 个人信息表）。 */
@SpringBootTest(properties = "LELEXUE_SVC_KEY_MATH=test-service-key")
@AutoConfigureMockMvc
class AccountExportApiTest {

    private static final String PASSWORD = "parent-pass-123";
    private static final String STUDENT_PASSWORD = "student-pass-123";
    private static final String URL = "/api/identity/students/x-s1/export";

    @Autowired private MockMvc mvc;
    @Autowired private Flyway flyway;
    @Autowired private IdentityService identity;
    @Autowired private SessionService sessions;
    @Autowired private FeedbackService feedback;

    private String studentToken;
    private String parentToken;
    private String otherParentToken;
    private String otherStudentToken;
    private String operatorToken;

    private static MockHttpServletRequestBuilder svc(MockHttpServletRequestBuilder b) {
        return b.header("X-Lelexue-Caller", "math").header("X-Lelexue-Service-Name", "math")
                .header("X-Lelexue-Service-Key", "test-service-key");
    }

    @BeforeEach
    void setUp() throws Exception {
        flyway.clean();
        flyway.migrate();
        identity.registerParent("x-p1", null);
        identity.setParentCredential("x-p1", "exportparent1", PASSWORD);
        identity.createStudent("x-p1", "x-s1", "exportstu1", STUDENT_PASSWORD);
        identity.registerParent("x-p2", null);
        identity.setParentCredential("x-p2", "exportparent2", PASSWORD);
        identity.createStudent("x-p2", "x-s2", "exportstu2", STUDENT_PASSWORD);
        identity.setStage("x-s1", "primary");
        identity.recordConsent("x-p1", "x-s1", "personal-info", true, PASSWORD);
        identity.recordConsent("x-p1", "x-s1", "push", false, PASSWORD, "v1");
        identity.login("exportstu1", STUDENT_PASSWORD, "student", "10.0.0.7");
        identity.login("exportstu2", STUDENT_PASSWORD, "student", "10.0.0.8");
        identity.registerOperator("op-x", "exportoper1", "operator-pass-1");
        studentToken = sessions.issue("x-s1", AccountKind.STUDENT).token();
        parentToken = sessions.issue("x-p1", AccountKind.PARENT).token();
        otherParentToken = sessions.issue("x-p2", AccountKind.PARENT).token();
        otherStudentToken = sessions.issue("x-s2", AccountKind.STUDENT).token();
        operatorToken = sessions.issue("op-x", AccountKind.OPERATOR).token();
        feedback.submit("x-s1", AccountKind.STUDENT, new FeedbackService.SubmitRequest(
                "video", "english", "U1", "L3", "film-u1", 42, "correction", "word-3", "wrong_answer", "apple", null,
                null, null, "scene-7", null, "content_error", null, "1.0.0"));
        feedback.submit("x-s2", AccountKind.STUDENT, new FeedbackService.SubmitRequest(
                "video", "english", "U1", "L3", "film-u1", 43, "correction", "word-4", "wrong_answer", "pear", null,
                null, null, "scene-8", null, "content_error", null, "1.0.0"));
    }

    @Test
    void parentExportsOwnStudentWithAllIdentityTables() throws Exception {
        mvc.perform(svc(get(URL)).header(IdentityController.SESSION_HEADER, parentToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.studentId").value("x-s1"))
                .andExpect(jsonPath("$.account.userId").value("x-s1"))
                .andExpect(jsonPath("$.account.loginName").value("exportstu1"))
                .andExpect(jsonPath("$.account.stage").value("primary"))
                .andExpect(jsonPath("$.guardianConsents.length()").value(2))
                .andExpect(jsonPath("$.guardianConsents[1].purpose").value("push"))
                .andExpect(jsonPath("$.guardianConsents[1].textVersion").value("v1"))
                .andExpect(jsonPath("$.loginAudit.length()").value(1))
                .andExpect(jsonPath("$.loginAudit[0].sourceIp").value("10.0.0.7"))
                .andExpect(jsonPath("$.sessions.length()").value(1))
                .andExpect(jsonPath("$.feedback.length()").value(1))
                .andExpect(jsonPath("$.feedback[0].expected").value("apple"))
                .andExpect(jsonPath("$.birthYearChanges.length()").value(0));
    }

    @Test
    void exportHasNoPasswordTokensOrOtherPeople() throws Exception {
        String body = mvc.perform(svc(get(URL)).header(IdentityController.SESSION_HEADER, parentToken))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
        for (String forbidden : new String[]{"passwordHash", "password_hash", "$argon", "tokenHash", studentToken,
                parentToken, "x-p1", "x-p2", "x-s2", "exportparent", "exportstu2", "10.0.0.8", "pear", "op-x"}) {
            assertFalse(body.contains(forbidden), "export must not contain " + forbidden);
        }
    }

    @Test
    void studentExportsSelfAndOperatorExportsAny() throws Exception {
        mvc.perform(svc(get(URL)).header(IdentityController.SESSION_HEADER, studentToken))
                .andExpect(status().isOk()).andExpect(jsonPath("$.studentId").value("x-s1"));
        mvc.perform(svc(get(URL)).header("X-Lelexue-Operator-Token", operatorToken))
                .andExpect(status().isOk()).andExpect(jsonPath("$.account.userId").value("x-s1"));
    }

    @Test
    void othersAndAnonymousAreRejected() throws Exception {
        mvc.perform(svc(get(URL))).andExpect(status().isUnauthorized());
        mvc.perform(svc(get(URL)).header(IdentityController.SESSION_HEADER, otherParentToken))
                .andExpect(status().isForbidden());
        mvc.perform(svc(get(URL)).header(IdentityController.SESSION_HEADER, otherStudentToken))
                .andExpect(status().isForbidden());
        // 家长会话放在运营头里也不行
        mvc.perform(svc(get(URL)).header("X-Lelexue-Operator-Token", parentToken))
                .andExpect(status().isForbidden());
    }

    @Test
    void unknownOrNonStudentIdIsNotFoundForOperator() throws Exception {
        mvc.perform(svc(get("/api/identity/students/nobody/export")).header("X-Lelexue-Operator-Token", operatorToken))
                .andExpect(status().isNotFound());
        mvc.perform(svc(get("/api/identity/students/x-p1/export")).header("X-Lelexue-Operator-Token", operatorToken))
                .andExpect(status().isNotFound());
    }
}
