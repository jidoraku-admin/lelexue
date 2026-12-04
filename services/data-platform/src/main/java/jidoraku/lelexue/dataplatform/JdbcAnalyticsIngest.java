package jidoraku.lelexue.dataplatform;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.SQLException;
import java.time.Clock;
import javax.sql.DataSource;

/**
 * 埋点接收端（D-22a）：按 eventId 去重入库。至少一次投递下，同一 eventId 只入库一次；
 * 主键冲突视为重复，其他错误抛出，调用方可重投。不使用 INSERT IGNORE，避免截断被静默吞掉。
 */
public final class JdbcAnalyticsIngest {

    private final DataSource dataSource;
    private final Clock clock;

    public JdbcAnalyticsIngest(DataSource dataSource, Clock clock) {
        this.dataSource = dataSource;
        this.clock = clock;
    }

    /** 返回 true 表示首次入库，false 表示重复投递（已忽略）。 */
    public boolean ingest(AnalyticsEvent e) {
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement("""
                     INSERT INTO analytics_event
                       (event_id, user_id, subject, event_type, unit_code, props_json, occurred_at, received_at)
                     VALUES (?, ?, ?, ?, ?, ?, ?, ?)""")) {
            ps.setString(1, e.eventId());
            ps.setString(2, e.userId());
            ps.setString(3, e.subject());
            ps.setString(4, e.type());
            ps.setString(5, e.unitCode());
            ps.setString(6, e.propsJson());
            ps.setObject(7, JdbcOutboxStore.utc(e.occurredAt()));
            ps.setObject(8, JdbcOutboxStore.utc(clock.instant()));
            ps.executeUpdate();
            return true;
        } catch (SQLException ex) {
            if (JdbcOutboxStore.isDuplicateKey(ex)) return false;
            throw new IllegalStateException("埋点入库失败，可重投", ex);
        }
    }
}
