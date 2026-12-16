package jidoraku.lelexue.dataplatform;

import com.fasterxml.jackson.databind.JsonNode;
import java.time.Clock;

/**
 * D-28 掌握事件接收：POST {@link #PATH}，载荷 userId、subject、knowledgePointId、level、achievedAt
 * （与英语 masteryChangedPayload 一致）。eventId 由数据平台按业务键生成（{@link MasteryEventIds}），
 * 写入发件箱；同一业务键重复上报返回 200（0029 第 5 条）。
 */
public final class MasteryEventReceiver extends AuthedJsonReceiver {

    public static final String PATH = "/api/data-platform/mastery/events";

    private final JdbcOutboxStore outbox;
    private final Clock clock;

    public MasteryEventReceiver(SessionVerifier sessions, JdbcOutboxStore outbox, Clock clock) {
        super(sessions);
        this.outbox = outbox;
        this.clock = clock;
    }

    @Override
    ReceiveResult store(String userId, JsonNode n) {
        String subject = text(n, "subject");
        KnowledgePointId kp = new KnowledgePointId(text(n, "knowledgePointId"));
        JsonNode lv = n.get("level");
        if (lv == null || !lv.isIntegralNumber()) throw new IllegalArgumentException("level 必须是整数");
        int level = lv.asInt();
        MasteryChangedEvent e = new MasteryChangedEvent(MasteryEventIds.of(subject, userId, kp, level),
                userId, subject, kp, level, instant(n, "achievedAt"));
        return outbox.appendIfAbsent(e, clock.instant()) ? ReceiveResult.ACCEPTED : ReceiveResult.DUPLICATE;
    }
}
