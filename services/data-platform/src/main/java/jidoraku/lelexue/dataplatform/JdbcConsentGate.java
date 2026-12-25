package jidoraku.lelexue.dataplatform;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import javax.sql.DataSource;

/**
 * 只读查询身份服务的 identity_guardian_consent（只追加表，撤回为新行 granted=false）：
 * 该学生 purpose='personal-info' 的最新一行 granted=false 即视为已撤回；从未有记录不算撤回（保持既有行为）。
 * 重新授权会追加 granted=true 的新行，即恢复写入。不保存任何内容，要求 dataSource 只读。
 */
public final class JdbcConsentGate implements ConsentGate {

    static final String PURPOSE = "personal-info";

    private final DataSource dataSource;

    public JdbcConsentGate(DataSource dataSource) {
        this.dataSource = dataSource;
    }

    @Override
    public boolean isPersonalInfoWithdrawn(String studentId) {
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT granted FROM identity_guardian_consent WHERE student_id = ? AND purpose = ? "
                             + "ORDER BY id DESC LIMIT 1")) {
            ps.setString(1, studentId);
            ps.setString(2, PURPOSE);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() && !rs.getBoolean(1);
            }
        } catch (SQLException e) {
            throw new IllegalStateException("consent lookup failed", e);
        }
    }
}
