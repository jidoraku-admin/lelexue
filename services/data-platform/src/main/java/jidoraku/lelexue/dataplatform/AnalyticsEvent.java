package jidoraku.lelexue.dataplatform;

import java.time.Instant;
import java.util.Map;
import java.util.Set;
import java.util.TreeMap;

/**
 * 接收端的埋点事件（对应英语 analytics.dart 的 AnalyticsEvent，加上 eventId、userId、subject）。
 * 属性键必须在白名单内，值只允许字符串、数字、布尔；不接收姓名、照片、语音。
 */
public record AnalyticsEvent(
        String eventId, String userId, String subject, String type,
        String unitCode, Map<String, Object> props, Instant occurredAt) {

    public static final Set<String> TYPES = Set.of(
            "login", "practice_submit", "acceptance_submit",
            "review_complete", "daily_plan_complete", "remediation_complete",
            "diagnostic_complete", "first_outpost_complete");

    public static final Set<String> PROP_KEYS = Set.of(
            "levelId", "source", "questions", "correct", "total", "passed",
            "startBand", "answered", "stoppedEarly", "attempts", "elapsedSeconds", "withinBudget");

    public AnalyticsEvent {
        require(eventId, "eventId", 64);
        require(userId, "userId", 64);
        require(subject, "subject", 32);
        if (!TYPES.contains(type)) throw new IllegalArgumentException("未知事件类型：" + type);
        if (unitCode != null && unitCode.length() > 32) throw new IllegalArgumentException("unitCode 过长");
        if (occurredAt == null) throw new IllegalArgumentException("occurredAt 不能为空");
        props = props == null ? Map.of() : props;
        for (var e : props.entrySet()) {
            if (!PROP_KEYS.contains(e.getKey())) {
                throw new IllegalArgumentException("埋点属性不在白名单内：" + e.getKey());
            }
            Object v = e.getValue();
            if (!(v instanceof String || v instanceof Number || v instanceof Boolean)) {
                throw new IllegalArgumentException("埋点属性值类型不支持：" + e.getKey());
            }
        }
        props = Map.copyOf(props);
    }

    private static void require(String v, String name, int max) {
        if (v == null || v.isBlank()) throw new IllegalArgumentException(name + " 不能为空");
        if (v.length() > max) throw new IllegalArgumentException(name + " 超过 " + max + " 字符");
    }

    /** 键排序的简单 JSON，便于稳定存储。 */
    String propsJson() {
        StringBuilder sb = new StringBuilder("{");
        boolean first = true;
        for (var e : new TreeMap<>(props).entrySet()) {
            if (!first) sb.append(',');
            first = false;
            sb.append('"').append(e.getKey()).append("\":");
            Object v = e.getValue();
            if (v instanceof String s) {
                sb.append('"').append(s.replace("\\", "\\\\").replace("\"", "\\\"")
                        .replace("\n", "\\n").replace("\r", "\\r").replace("\t", "\\t")).append('"');
            } else {
                sb.append(v);
            }
        }
        return sb.append('}').toString();
    }
}
