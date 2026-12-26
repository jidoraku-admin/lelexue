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

import javax.sql.DataSource;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** S-74-b：账号数据删除；删除后按 data-inventory.md 的 identity 个人信息表查无该用户数据（审计除外）。 */
@SpringBootTest(properties = "LELEXUE_SVC_KEY_MATH=test-service-key")
@AutoConfigureMockMvc
class AccountDeletionApiTest {

    private static final String PASSWORD = "parent-pass-123";
    private static final String STUDENT_PASSWORD = "student-pass-123";
    private static final String URL = "/api/identity/students/d-s1/data";

    @Autowired private MockMvc mvc;
    @Autowired private Flyway flyway;
    @Autowired private IdentityService identity;
    @Autowired private SessionService sessions;
    @Autowired private FeedbackService feedback;
    @Autowired private DataSource dataSource;

    private String studentToken;
    private String parentToken;
    private String otherParentToken;
    private String operatorToken;

    private static MockHttpServletRequestBuilder svc(MockHttpServletRequestBuilder b) {
        return b.header("X-Lelexue-Caller", "math").header("X-Lelexue-Service-Name", "math")
                .header("X-Lelexue-Service-Key", "test-service-key");
    }

    @BeforeEach
    void setUp() throws Exception {
        flyway.clean();
        flyway.migrate();
        identity.registerParent("d-p1", null);
        identity.setParentCredential("d-p1", "delparent1", PASSWORD);
        identity.createStudent("d-p1", "d-s1", "delstu1", STUDENT_PASSWORD);
        identity.createStudent("d-p1", "d-s3", "delstu3", STUDENT_PASSWORD);
        identity.registerParent("d-p2", null);
        identity.setParentCredential("d-p2", "delparent2", PASSWORD);
        identity.recordConsent("d-p1", "d-s1", "personal-info", true, PASSWORD);
        identity.recordConsent("d-p1", "d-s3", "personal-info", true, PASSWORD);
        identity.login("delstu1", STUDENT_PASSWORD, "student", "10.0.0.7");
        identity.login("delstu3", STUDENT_PASSWORD, "student", "10.0.0.9");
        identity.registerOperator("op-d", "deloper1", "operator-pass-1");
        studentToken = sessions.issue("d-s1", AccountKind.STUDENT).token();
        sessions.issue("d-s3", AccountKind.STUDENT);
        parentToken = sessions.issue("d-p1", AccountKind.PARENT).token();
        otherParentToken = sessions.issue("d-p2", AccountKind.PARENT).token();
        operatorToken = sessions.issue("op-d", AccountKind.OPERATOR).token();
        for (String s : new String[]{"d-s1", "d-s3"}) {
            feedback.submit(s, AccountKind.STUDENT, new FeedbackService.SubmitRequest(
                    "video", "english", "U1", "L3", "film-u1", 42, "correction", "word-3", "wrong_answer", "apple",
                    null, null, null, "scene-7", null, "content_error", null, "1.0.0"));
        }
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "INSERT INTO identity_birth_year_audit (operator_id, target_id) VALUES ('op-d', ?)")) {
            ps.setString(1, "d-s1");
            ps.executeUpdate();
        }
    }

    private int count(String sql, String id) throws Exception {
        try (Connection c = dataSource.getConnection(); PreparedStatement ps = c.prepareStatement(sql)) {
            ps.setString(1, id);
            try (ResultSet rs = ps.executeQuery()) {
                rs.next();
                return rs.getInt(1);
            }
        }
    }

    private void assertNoDataOf(String id, int expected) throws Exception {
        assertEquals(expected, count("SELECT COUNT(*) FROM identity_account WHERE user_id = ?", id));
        assertEquals(expected, count("SELECT COUNT(*) FROM identity_session WHERE user_id = ?", id));
        assertEquals(expected, count("SELECT COUNT(*) FROM identity_login_audit WHERE user_id = ?", id));
        assertEquals(expected, count("SELECT COUNT(*) FROM identity_guardian_consent WHERE student_id = ?", id));
        assertEquals(expected, count("SELECT COUNT(*) FROM identity_feedback WHERE account_id = ?", id));
    }

    @Test
    void operatorDeletesAllDataAndOthersStayAndAuditHasNoContent() throws Exception {
        mvc.perform(svc(delete(URL)).header("X-Lelexue-Operator-Token", operatorToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.deleted").value(true))
                .andExpect(jsonPath("$.account").value(1))
                .andExpect(jsonPath("$.guardianConsents").value(1))
                .andExpect(jsonPath("$.birthYearChanges").value(1));
        assertNoDataOf("d-s1", 0);
        assertEquals(0, count("SELECT COUNT(*) FROM identity_birth_year_audit WHERE target_id = ?", "d-s1"));
        // 兄弟账号与家长不受影响
        assertNoDataOf("d-s3", 1);
        assertEquals(1, count("SELECT COUNT(*) FROM identity_account WHERE user_id = ?", "d-p1"));
        // 审计只记操作者与目标编号
        assertEquals(1, count("SELECT COUNT(*) FROM identity_account_deletion_audit WHERE target_id = ?", "d-s1"));
        assertEquals(1, count("SELECT COUNT(*) FROM identity_account_deletion_audit WHERE target_id = ? "
                + "AND actor_id = 'op-d'", "d-s1"));
        // 删除后该学生不能再登录
        try {
            identity.login("delstu1", STUDENT_PASSWORD, "student", "10.0.0.7");
            throw new AssertionError("login after deletion must fail");
        } catch (CredentialException expected) {
            // ok
        }
    }

    @Test
    void deletedFlagTurnsTrueOnlyAfterDeletion() throws Exception {
        String flag = "/api/identity/students/d-s1/deleted";
        mvc.perform(svc(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get(flag)))
                .andExpect(status().isOk()).andExpect(jsonPath("$.deleted").value(false));
        mvc.perform(svc(delete(URL)).header("X-Lelexue-Operator-Token", operatorToken)).andExpect(status().isOk());
        mvc.perform(svc(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get(flag)))
                .andExpect(status().isOk()).andExpect(jsonPath("$.deleted").value(true));
        mvc.perform(svc(org.springframework.test.web.servlet.request.MockMvcRequestBuilders
                        .get("/api/identity/students/never-existed/deleted")))
                .andExpect(status().isOk()).andExpect(jsonPath("$.deleted").value(false));
    }

    @Test
    void deletionIsIdempotent() throws Exception {
        mvc.perform(svc(delete(URL)).header("X-Lelexue-Operator-Token", operatorToken)).andExpect(status().isOk());
        mvc.perform(svc(delete(URL)).header("X-Lelexue-Operator-Token", operatorToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.deleted").value(false))
                .andExpect(jsonPath("$.account").value(0));
        assertEquals(1, count("SELECT COUNT(*) FROM identity_account_deletion_audit WHERE target_id = ?", "d-s1"));
    }

    @Test
    void parentMustConfirmWithPassword() throws Exception {
        mvc.perform(svc(delete(URL)).header(IdentityController.SESSION_HEADER, parentToken))
                .andExpect(status().isUnauthorized());
        mvc.perform(svc(delete(URL)).header(IdentityController.SESSION_HEADER, parentToken)
                        .contentType(MediaType.APPLICATION_JSON).content("{\"parentPassword\":\"wrong-pass-999\"}"))
                .andExpect(status().isUnauthorized());
        assertNoDataOf("d-s1", 1);
        mvc.perform(svc(delete(URL)).header(IdentityController.SESSION_HEADER, parentToken)
                        .contentType(MediaType.APPLICATION_JSON).content("{\"parentPassword\":\"" + PASSWORD + "\"}"))
                .andExpect(status().isOk()).andExpect(jsonPath("$.deleted").value(true));
        assertNoDataOf("d-s1", 0);
    }

    @Test
    void studentOtherParentAndAnonymousAreRejected() throws Exception {
        mvc.perform(svc(delete(URL))).andExpect(status().isUnauthorized());
        mvc.perform(svc(delete(URL)).header(IdentityController.SESSION_HEADER, studentToken))
                .andExpect(status().isForbidden());
        mvc.perform(svc(delete(URL)).header(IdentityController.SESSION_HEADER, otherParentToken)
                        .contentType(MediaType.APPLICATION_JSON).content("{\"parentPassword\":\"" + PASSWORD + "\"}"))
                .andExpect(status().isForbidden());
        mvc.perform(svc(delete(URL)).header("X-Lelexue-Operator-Token", parentToken))
                .andExpect(status().isForbidden());
        assertNoDataOf("d-s1", 1);
    }
}
