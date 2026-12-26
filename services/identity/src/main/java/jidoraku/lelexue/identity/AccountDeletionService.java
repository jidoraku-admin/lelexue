package jidoraku.lelexue.identity;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import javax.sql.DataSource;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * 账号数据删除（S-74-b）：删除某学生在 identity 侧的全部个人数据，范围对照
 * docs/architecture/shared/data-inventory.md 第 1 节 identity 服务且「个人信息＝是」的表。
 * 一个事务内完成，失败整体回滚，可重试；账号已不存在时幂等返回 deleted=false。
 * 删除审计只记时间、操作者、目标编号（identity_account_deletion_audit）。
 * 监护人同意证明是否保留、审计保留多久【待律师定】：此处按任务口径一并删除，审计行缺省不清理。
 */
@Service
public class AccountDeletionService {

    private final DataSource dataSource;

    @Autowired
    public AccountDeletionService(DataSource dataSource) {
        this.dataSource = dataSource;
    }

    /** 返回各表删除行数；学生账号不存在时全部为 0 且不写审计。 */
    public Map<String, Object> deleteStudent(String actorId, String studentId) {
        try (Connection c = dataSource.getConnection()) {
            c.setAutoCommit(false);
            try {
                boolean exists;
                try (PreparedStatement ps = c.prepareStatement(
                        "SELECT 1 FROM identity_account WHERE user_id = ? AND kind = 'STUDENT'")) {
                    ps.setString(1, studentId);
                    try (ResultSet rs = ps.executeQuery()) {
                        exists = rs.next();
                    }
                }
                Map<String, Object> out = new LinkedHashMap<>();
                out.put("studentId", studentId);
                out.put("deleted", exists);
                out.put("sessions", exists ? del(c, "identity_session", "user_id", studentId) : 0);
                out.put("loginAudit", exists ? del(c, "identity_login_audit", "user_id", studentId) : 0);
                out.put("guardianConsents", exists ? del(c, "identity_guardian_consent", "student_id", studentId) : 0);
                out.put("birthYearChanges", exists ? del(c, "identity_birth_year_audit", "target_id", studentId) : 0);
                out.put("feedback", exists ? del(c, "identity_feedback", "account_id", studentId) : 0);
                out.put("account", exists ? del(c, "identity_account", "user_id", studentId) : 0);
                if (exists) {
                    try (PreparedStatement ps = c.prepareStatement(
                            "INSERT INTO identity_account_deletion_audit (actor_id, target_id) VALUES (?, ?)")) {
                        ps.setString(1, actorId);
                        ps.setString(2, studentId);
                        ps.executeUpdate();
                    }
                }
                c.commit();
                return out;
            } catch (SQLException | RuntimeException e) {
                c.rollback();
                throw e;
            }
        } catch (SQLException e) {
            throw new IdentityException("delete failed: " + e.getMessage());
        }
    }

    /** 该学生是否已被删除：账号不存在且删除审计里有目标编号。供客户端下次登录时清除本机数据（S-74-b）。 */
    public boolean wasDeleted(String studentId) {
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT 1 FROM identity_account_deletion_audit a WHERE a.target_id = ? "
                             + "AND NOT EXISTS (SELECT 1 FROM identity_account WHERE user_id = ?)")) {
            ps.setString(1, studentId);
            ps.setString(2, studentId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        } catch (SQLException e) {
            throw new IdentityException("deletion lookup failed: " + e.getMessage());
        }
    }

    private static int del(Connection c, String table, String column, String studentId) throws SQLException {
        try (PreparedStatement ps = c.prepareStatement("DELETE FROM " + table + " WHERE " + column + " = ?")) {
            ps.setString(1, studentId);
            return ps.executeUpdate();
        }
    }
}
