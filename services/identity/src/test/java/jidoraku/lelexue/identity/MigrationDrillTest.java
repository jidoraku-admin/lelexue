package jidoraku.lelexue.identity;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.zaxxer.hikari.HikariDataSource;
import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.List;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;

/**
 * S-68-d 空库迁移演练：对一个全新的空 MySQL 8 库从零跑全部迁移，
 * 并核对库与所有表字符集为 utf8mb4。仅在设置 IDENTITY_DRILL_URL 时运行
 * （由 scripts/ops/migration_drill.sh 驱动），日常测试不受影响。
 */
@EnabledIfEnvironmentVariable(named = "IDENTITY_DRILL_URL", matches = ".+")
class MigrationDrillTest {

    @Test
    void migratesFromEmptyDatabaseWithUtf8mb4() throws Exception {
        try (HikariDataSource ds = new HikariDataSource()) {
            ds.setJdbcUrl(System.getenv("IDENTITY_DRILL_URL"));
            ds.setUsername(System.getenv("IDENTITY_DRILL_USER"));
            ds.setPassword(System.getenv("IDENTITY_DRILL_PASSWORD"));
            ds.setMaximumPoolSize(10);
            var result = Flyway.configure().dataSource(ds).load().migrate();
            assertTrue(result.migrationsExecuted > 0, "空库应执行迁移");
            assertTrue(result.success);
            System.out.println("DRILL migrationsExecuted=" + result.migrationsExecuted
                    + " target=" + result.targetSchemaVersion);
            try (Connection c = ds.getConnection(); Statement st = c.createStatement()) {
                try (ResultSet rs = st.executeQuery("SELECT @@character_set_database")) {
                    rs.next();
                    assertEquals("utf8mb4", rs.getString(1));
                }
                List<String> bad = new ArrayList<>();
                try (ResultSet rs = st.executeQuery(
                        "SELECT table_name, table_collation FROM information_schema.tables "
                                + "WHERE table_schema = DATABASE() AND table_type = 'BASE TABLE'")) {
                    while (rs.next()) {
                        if (rs.getString(2) == null || !rs.getString(2).startsWith("utf8mb4")) {
                            bad.add(rs.getString(1) + ":" + rs.getString(2));
                        }
                    }
                }
                assertTrue(bad.isEmpty(), "非 utf8mb4 的表：" + bad);
            }
        }
    }
}
