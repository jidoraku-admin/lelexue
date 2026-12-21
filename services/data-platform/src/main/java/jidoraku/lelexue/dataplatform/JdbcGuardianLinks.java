package jidoraku.lelexue.dataplatform;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import javax.sql.DataSource;

/** 只读查询身份服务的 identity_account（学生行的 parent_id 指向家长），要求 dataSource 有只读权限（与 JdbcSessionVerifier 同库）。 */
public final class JdbcGuardianLinks implements GuardianLinks {

    private final DataSource dataSource;

    public JdbcGuardianLinks(DataSource dataSource) {
        this.dataSource = dataSource;
    }

    @Override
    public boolean isGuardianOf(String parentId, String studentId) {
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT 1 FROM identity_account WHERE user_id = ? AND parent_id = ?")) {
            ps.setString(1, studentId);
            ps.setString(2, parentId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        } catch (SQLException e) {
            throw new IllegalStateException("guardian link lookup failed", e);
        }
    }
}
