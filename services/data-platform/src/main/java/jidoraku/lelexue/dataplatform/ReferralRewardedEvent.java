package jidoraku.lelexue.dataplatform;

import java.time.Instant;
import java.util.Set;

/** D-17：共通 S-24-c ReferralRewarded 在数据平台侧的接收模型。取值与 referral_reward.dart 枚举一致。 */
public record ReferralRewardedEvent(
        String eventId, String referrerId, String refereeId,
        String trigger, String kind, int amount, Instant occurredAt) {

    public static final Set<String> TRIGGERS = Set.of("registered", "paid");
    public static final Set<String> KINDS = Set.of("points", "durationDays");

    public ReferralRewardedEvent {
        require(eventId, "eventId");
        require(referrerId, "referrerId");
        require(refereeId, "refereeId");
        if (!TRIGGERS.contains(trigger)) throw new IllegalArgumentException("未知触发：" + trigger);
        if (!KINDS.contains(kind)) throw new IllegalArgumentException("未知奖励种类：" + kind);
        if (amount <= 0) throw new IllegalArgumentException("amount 必须 > 0");
        if (occurredAt == null) throw new IllegalArgumentException("occurredAt 不能为空");
    }

    private static void require(String v, String name) {
        if (v == null || v.isBlank()) throw new IllegalArgumentException(name + " 不能为空");
        if (v.length() > 64) throw new IllegalArgumentException(name + " 超过 64 字符");
    }
}
