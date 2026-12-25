package jidoraku.lelexue.identity;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import javax.sql.DataSource;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * 账号数据导出（S-74-c）：返回某学生在 identity 侧的全部个人数据，范围对照
 * docs/architecture/shared/data-inventory.md 第 1 节中 identity 服务且「个人信息＝是」的表。
 * 不导出：口令摘要、会话令牌摘要、他人账号编号（家长、运营）、审核内部字段。
 * 保留期与删除后是否保留审计【待律师定】，本类只读，不删不改。
 */
@Service
public class AccountExportService {

    private final DataSource dataSource;

    @Autowired
    public AccountExportService(DataSource dataSource) {
        this.dataSource = dataSource;
    }

    /** 家长编号（仅用于调用方做归属校验，不进入导出内容）；账号不存在或不是学生返回 null。 */
    public String parentOfStudent(String studentId) {
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT parent_id FROM identity_account WHERE user_id = ? AND kind = 'STUDENT'")) {
            ps.setString(1, studentId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    return null;
                }
                String parent = rs.getString(1);
                return parent == null ? "" : parent;
            }
        } catch (SQLException e) {
            throw new IdentityException("export lookup failed: " + e.getMessage());
        }
    }

    public Map<String, Object> export(String studentId) {
        try (Connection c = dataSource.getConnection()) {
            Map<String, Object> account = one(c,
                    "SELECT user_id, kind, login_name, stage, birth_year, must_change_password "
                            + "FROM identity_account WHERE user_id = ? AND kind = 'STUDENT'", studentId,
                    "userId", "kind", "loginName", "stage", "birthYear", "mustChangePassword");
            if (account == null) {
                throw new IdentityException(IdentityException.NOT_FOUND, "student not found");
            }
            Map<String, Object> out = new LinkedHashMap<>();
            out.put("studentId", studentId);
            out.put("account", account);
            out.put("sessions", rows(c,
                    "SELECT issued_at, expires_at, revoked_at FROM identity_session WHERE user_id = ? ORDER BY id",
                    studentId, "issuedAt", "expiresAt", "revokedAt"));
            out.put("loginAudit", rows(c,
                    "SELECT occurred_at, success, source_ip FROM identity_login_audit WHERE user_id = ? ORDER BY id",
                    studentId, "occurredAt", "success", "sourceIp"));
            out.put("guardianConsents", rows(c,
                    "SELECT occurred_at, purpose, granted, text_version FROM identity_guardian_consent "
                            + "WHERE student_id = ? ORDER BY id",
                    studentId, "occurredAt", "purpose", "granted", "textVersion"));
            out.put("birthYearChanges", rows(c,
                    "SELECT occurred_at FROM identity_birth_year_audit WHERE target_id = ? ORDER BY id",
                    studentId, "occurredAt"));
            out.put("feedback", rows(c,
                    "SELECT created_at, submitter_role, age_band, target_kind, subject, unit, lesson, target_id, "
                            + "position_sec, kind, wrong_target, wrong_kind, expected, textbook_page, reasons, rating, "
                            + "scene_id, recent_ops, category, text, app_version, status "
                            + "FROM identity_feedback WHERE account_id = ? ORDER BY id",
                    studentId, "createdAt", "submitterRole", "ageBand", "targetKind", "subject", "unit", "lesson",
                    "targetId", "positionSec", "kind", "wrongTarget", "wrongKind", "expected", "textbookPage",
                    "reasons", "rating", "sceneId", "recentOps", "category", "text", "appVersion", "status"));
            return out;
        } catch (SQLException e) {
            throw new IdentityException("export failed: " + e.getMessage());
        }
    }

    private static Map<String, Object> one(Connection c, String sql, String studentId, String... names)
            throws SQLException {
        List<Map<String, Object>> list = rows(c, sql, studentId, names);
        return list.isEmpty() ? null : list.get(0);
    }

    private static List<Map<String, Object>> rows(Connection c, String sql, String studentId, String... names)
            throws SQLException {
        try (PreparedStatement ps = c.prepareStatement(sql)) {
            ps.setString(1, studentId);
            try (ResultSet rs = ps.executeQuery()) {
                List<Map<String, Object>> out = new ArrayList<>();
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    for (int i = 0; i < names.length; i++) {
                        Object v = rs.getObject(i + 1);
                        if (v instanceof java.sql.Timestamp ts) {
                            v = ts.toInstant().toString();
                        }
                        row.put(names[i], v);
                    }
                    out.add(row);
                }
                return out;
            }
        }
    }
}
