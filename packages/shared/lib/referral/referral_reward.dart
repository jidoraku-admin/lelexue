/// 分享与推荐奖励规则接口定义（S-24-a）。
///
/// 依据 决定 0004（只奖励真实注册与付费，不诱导分享）、0011、0027、0049 第 1 条。
/// - 奖励口径与数值由管理员后台设定：本文件没有任何默认数值，调用方必须传入 [ReferralRewardRule]。
/// - 只有「被推荐人真实注册」「被推荐人真实付费」两类事件可触发奖励；分享、点击、浏览不触发。
/// - 奖励种类只能是积分或学习/会员时长，不得为现金或实物（0004 红线，见 [ReferralRewardKind]）。
/// - 发放按 [ReferralEvent.eventId] 幂等；实现见 S-24-b。
/// 上线前口径须法务复核（0030 第 11 条）；本接口不阻塞开发（0049）。
library referral_reward;

import '../core/core.dart';

/// 可触发奖励的事件类型。
enum ReferralTrigger {
  /// 被推荐人完成真实注册。
  registered,

  /// 被推荐人完成真实付费。
  paid,
}

/// 奖励种类。不含现金与实物（0004）。
enum ReferralRewardKind {
  /// 积分（经 S-22 积分流水入账）。
  points,

  /// 学习或会员时长（天），兑换口径见 S-33。
  durationDays,
}

/// 后台下发的单条规则。数值无默认。
class ReferralRewardRule {
  ReferralRewardRule({
    required this.trigger,
    required this.kind,
    required this.amount,
    this.maxRewardsPerReferrer,
  }) {
    if (amount <= 0) {
      throw ArgumentError.value(amount, 'amount', 'must be > 0');
    }
    final cap = maxRewardsPerReferrer;
    if (cap != null && cap <= 0) {
      throw ArgumentError.value(cap, 'maxRewardsPerReferrer', 'must be > 0');
    }
  }

  final ReferralTrigger trigger;
  final ReferralRewardKind kind;

  /// 每次奖励数量（积分数或天数），由后台配置。
  final int amount;

  /// 每个推荐人该规则累计可得次数上限；null 表示后台未设上限。
  final int? maxRewardsPerReferrer;
}

/// 被推荐人真实注册或付费事件（由身份与支付服务产生）。
class ReferralEvent {
  ReferralEvent({
    required this.eventId,
    required this.referrer,
    required this.referee,
    required this.trigger,
    required this.occurredAt,
  }) {
    if (eventId.isEmpty) {
      throw ArgumentError.value(eventId, 'eventId', 'must not be empty');
    }
    if (referrer == referee) {
      throw ArgumentError('referrer and referee must differ（不得自我推荐）');
    }
  }

  /// 事件唯一键，同一键只发放一次。
  final String eventId;
  final UserId referrer;
  final UserId referee;
  final ReferralTrigger trigger;

  /// UTC 时间。
  final DateTime occurredAt;
}

/// 一次奖励的计算结果。
class ReferralGrant {
  const ReferralGrant(this.kind, this.amount);
  final ReferralRewardKind kind;
  final int amount;
}

/// 按规则判定奖励。纯函数。
///
/// [alreadyGranted] 为该推荐人在同一规则下已获得次数（用于上限）。
/// 没有匹配规则、或已达上限，返回 null（不奖励）。
ReferralGrant? evaluateReferralReward(
  ReferralEvent event,
  List<ReferralRewardRule> rules, {
  required int alreadyGranted,
}) {
  if (alreadyGranted < 0) {
    throw ArgumentError.value(alreadyGranted, 'alreadyGranted', 'must be >= 0');
  }
  for (final r in rules) {
    if (r.trigger != event.trigger) continue;
    final cap = r.maxRewardsPerReferrer;
    if (cap != null && alreadyGranted >= cap) return null;
    return ReferralGrant(r.kind, r.amount);
  }
  return null;
}

/// 奖励发放服务接口（实现见 S-24-b）。
abstract class ReferralRewardService {
  /// 处理事件并发放奖励。同一 [ReferralEvent.eventId] 重复调用返回首次结果，不重复发放。
  /// 无规则配置（[rules] 为空）时返回 null，不自行假设数值。
  Future<ReferralGrant?> handle(
      ReferralEvent event, List<ReferralRewardRule> rules);
}
