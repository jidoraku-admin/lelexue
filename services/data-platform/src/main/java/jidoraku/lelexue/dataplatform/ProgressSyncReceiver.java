package jidoraku.lelexue.dataplatform;

import com.fasterxml.jackson.databind.JsonNode;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.SQLException;
import java.time.Clock;
import javax.sql.DataSource;

/**
 * D-28 进度同步接收：POST {@link #PATH}，载荷 userId、unit、progress（与英语 progress_sync_scope.dart 一致）。
 * 每个 (userId, unit) 只保留最新一份快照，重复上报覆盖同一行，天然幂等。
 */
public final class ProgressSyncReceiver extends AuthedJsonReceiver {

    public static final String PATH = "/api/data-platform/progress/sync";
    static final int MAX_PROGRESS_JSON = 8192;

    private final DataSource dataSource;
    private final Clock clock;

    public ProgressSyncReceiver(SessionVerifier sessions, DataSource dataSource, Clock clock) {
        super(sessions);
        this.dataSource = dataSource;
        this.clock = clock;
    }

    @Override
    ReceiveResult store(String userId, JsonNode n) {
        String unit = text(n, "unit");
        if (unit.length() > 32) throw new IllegalArgumentException("unit 过长");
        JsonNode p = n.get("progress");
        if (p == null || !p.isObject()) throw new IllegalArgumentException("progress 必须是对象");
        String json = p.toString();
        if (json.length() > MAX_PROGRESS_JSON) throw new IllegalArgumentException("progress 过大");
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement("""
                     INSERT INTO progress_snapshot (user_id, unit_code, progress_json, updated_at)
                     VALUES (?, ?, ?, ?)
                     ON DUPLICATE KEY UPDATE progress_json = VALUES(progress_json), updated_at = VALUES(updated_at)""")) {
            ps.setString(1, userId);
            ps.setString(2, unit);
            ps.setString(3, json);
            ps.setObject(4, JdbcOutboxStore.utc(clock.instant()));
            ps.executeUpdate();
            return ReceiveResult.ACCEPTED;
        } catch (SQLException ex) {
            throw new IllegalStateException("进度写入失败，可重投", ex);
        }
    }
}
