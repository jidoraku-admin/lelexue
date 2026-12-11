package jidoraku.lelexue.dataplatform;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.SQLException;
import java.time.Clock;
import javax.sql.DataSource;

/** D-17：推荐奖励事件按 eventId 去重入库；主键冲突视为重复，其他错误抛出供重投。 */
public final class JdbcReferralRewardIngest {

    private final DataSource dataSource;
    private final Clock clock;

    public JdbcReferralRewardIngest(DataSource dataSource, Clock clock) {
        this.dataSource = dataSource;
        this.clock = clock;
    }

    /** 返回 true 表示首次入库，false 表示重复投递。 */
    public boolean ingest(ReferralRewardedEvent e) {
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement("""
                     INSERT INTO referral_reward
                       (event_id, referrer_id, referee_id, trigger_type, kind, amount, occurred_at, received_at)
                     VALUES (?, ?, ?, ?, ?, ?, ?, ?)""")) {
            ps.setString(1, e.eventId());
            ps.setString(2, e.referrerId());
            ps.setString(3, e.refereeId());
            ps.setString(4, e.trigger());
            ps.setString(5, e.kind());
            ps.setInt(6, e.amount());
            ps.setObject(7, JdbcOutboxStore.utc(e.occurredAt()));
            ps.setObject(8, JdbcOutboxStore.utc(clock.instant()));
            ps.executeUpdate();
            return true;
        } catch (SQLException ex) {
            if (JdbcOutboxStore.isDuplicateKey(ex)) return false;
            throw new IllegalStateException("推荐奖励入库失败，可重投", ex);
        }
    }
}
