package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.sql.Connection;
import java.sql.ResultSet;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class ReferralRewardReceiverTest {

    private static final Instant T0 = Instant.parse("2026-12-11T10:00:00Z");
    private DataSource ds;
    private ReferralRewardReceiver on;

    @BeforeEach
    void setUp() {
        ds = MysqlTestDatabase.reset();
        on = new ReferralRewardReceiver(new JdbcReferralRewardIngest(ds, Clock.fixed(T0, ZoneOffset.UTC)), true);
    }

    private static String json(String id, String kind, String amount) {
        return "{\"eventId\":\"" + id + "\",\"referrerId\":\"u1\",\"refereeId\":\"u2\",\"trigger\":\"registered\","
                + "\"kind\":\"" + kind + "\",\"amount\":" + amount + ",\"occurredAt\":\"2026-12-11T09:00:00Z\"}";
    }

    private int count() throws Exception {
        try (Connection c = ds.getConnection();
             ResultSet rs = c.createStatement().executeQuery("SELECT COUNT(*) FROM referral_reward")) {
            rs.next();
            return rs.getInt(1);
        }
    }

    @Test
    void firstAcceptedThenDuplicate() throws Exception {
        assertEquals(AnalyticsReceiver.Outcome.ACCEPTED, on.receive(json("e1", "points", "10")));
        assertEquals(AnalyticsReceiver.Outcome.DUPLICATE, on.receive(json("e1", "points", "10")));
        assertEquals(1, count());
    }

    @Test
    void invalidPayloadsRejected() throws Exception {
        assertEquals(AnalyticsReceiver.Outcome.REJECTED, on.receive("not json"));
        assertEquals(AnalyticsReceiver.Outcome.REJECTED, on.receive(json("e1", "cash", "10")));
        assertEquals(AnalyticsReceiver.Outcome.REJECTED, on.receive(json("e1", "points", "0")));
        assertEquals(AnalyticsReceiver.Outcome.REJECTED, on.receive(json("e1", "points", "1.5")));
        assertEquals(0, count());
    }

    @Test
    void disabledSwitchReturnsRetryAndStoresNothing() throws Exception {
        var off = new ReferralRewardReceiver(
                new JdbcReferralRewardIngest(ds, Clock.fixed(T0, ZoneOffset.UTC)), false);
        assertEquals(AnalyticsReceiver.Outcome.RETRY, off.receive(json("e1", "points", "10")));
        assertEquals(0, count());
    }
}
