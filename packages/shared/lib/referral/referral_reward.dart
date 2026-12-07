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
    ReferralEvent event,
    List<ReferralRewardRule> rules,
  );
}

/// 奖励入账出口：由接入层对接积分流水（S-22）或时长兑换（S-33）。
/// 实现须把 eventId 作为幂等键，以便入账成功但记账失败后重试不重复入账。
abstract class ReferralGrantSink {
  Future<void> credit(UserId referrer, ReferralGrant grant, String eventId);
}

/// 一条已处理事件记录；[grant] 为 null 表示该事件处理过但未奖励。
class ReferralLedgerEntry {
  const ReferralLedgerEntry(this.grant);
  final ReferralGrant? grant;
}

/// 幂等与次数记录存储（持久化由接入层提供）。
abstract class ReferralLedger {
  Future<ReferralLedgerEntry?> find(String eventId);

  /// 推荐人在某触发类型下已获奖励次数。
  Future<int> grantedCount(UserId referrer, ReferralTrigger trigger);

  Future<void> record(ReferralEvent event, ReferralGrant? grant);
}

/// 内存账本，供测试与本地使用。
class InMemoryReferralLedger implements ReferralLedger {
  final Map<String, ReferralLedgerEntry> _entries = {};
  final Map<String, int> _counts = {};

  String _key(UserId u, ReferralTrigger t) => u.value + '|' + t.name;

  @override
  Future<ReferralLedgerEntry?> find(String eventId) async => _entries[eventId];

  @override
  Future<int> grantedCount(UserId referrer, ReferralTrigger trigger) async =>
      _counts[_key(referrer, trigger)] ?? 0;

  @override
  Future<void> record(ReferralEvent event, ReferralGrant? grant) async {
    _entries[event.eventId] = ReferralLedgerEntry(grant);
    if (grant != null) {
      final k = _key(event.referrer, event.trigger);
      _counts[k] = (_counts[k] ?? 0) + 1;
    }
  }
}

/// S-24-b：奖励发放实现。数值全部来自传入规则，无默认值。
///
/// 顺序：查账本（命中返回首次结果）→ 判定 → 入账 → 记账。
/// 入账失败不记账，异常上抛，重试同一 eventId 会再次入账（sink 按 eventId 去重）。
/// 同进程内同一 eventId 的并发调用合并为一次。
class ReferralRewardServiceImpl implements ReferralRewardService {
  ReferralRewardServiceImpl({required this.ledger, required this.sink});

  final ReferralLedger ledger;
  final ReferralGrantSink sink;
  final Map<String, Future<ReferralGrant?>> _inflight = {};

  @override
  Future<ReferralGrant?> handle(
    ReferralEvent event,
    List<ReferralRewardRule> rules,
  ) {
    final running = _inflight[event.eventId];
    if (running != null) return running;
    final f = _process(event, rules).whenComplete(() {
      _inflight.remove(event.eventId);
    });
    _inflight[event.eventId] = f;
    return f;
  }

  Future<ReferralGrant?> _process(
    ReferralEvent event,
    List<ReferralRewardRule> rules,
  ) async {
    final done = await ledger.find(event.eventId);
    if (done != null) return done.grant;
    if (rules.isEmpty) return null;
    final count = await ledger.grantedCount(event.referrer, event.trigger);
    final grant = evaluateReferralReward(event, rules, alreadyGranted: count);
    if (grant != null) {
      await sink.credit(event.referrer, grant, event.eventId);
    }
    await ledger.record(event, grant);
    return grant;
  }
}

/// S-24-c：奖励已发放事件，供数据平台（D-17 推荐回写，DP-M4）消费。
///
/// 只描述「已发生的奖励」，不含任何数值默认；[eventId] 沿用触发事件的键，
/// 下游按它去重，同一事件重复投递不得重复统计。
class ReferralRewarded {
  ReferralRewarded({
    required this.eventId,
    required this.referrer,
    required this.referee,
    required this.trigger,
    required this.kind,
    required this.amount,
    required this.occurredAt,
  }) {
    if (eventId.isEmpty) {
      throw ArgumentError.value(eventId, 'eventId', 'must not be empty');
    }
    if (amount <= 0) {
      throw ArgumentError.value(amount, 'amount', 'must be > 0');
    }
    if (!occurredAt.isUtc) {
      throw ArgumentError.value(occurredAt, 'occurredAt', 'must be UTC');
    }
  }

  final String eventId;
  final UserId referrer;
  final UserId referee;
  final ReferralTrigger trigger;
  final ReferralRewardKind kind;
  final int amount;
  final DateTime occurredAt;
}

/// 奖励事件发布出口：由数据平台接入层实现（具体传输见 D-17）。
/// 实现须按 [ReferralRewarded.eventId] 幂等。
abstract class ReferralRewardPublisher {
  Future<void> publish(ReferralRewarded event);
}

/// S-24-c：在发放服务外包一层，发放成功后发布 [ReferralRewarded]。
///
/// - 未奖励（返回 null）不发布。
/// - 发布失败不影响发放结果，错误交给 [onPublishError]（未设置则忽略）；
///   同一 eventId 再次 handle 命中账本后会重新发布，下游按 eventId 去重。
class PublishingReferralRewardService implements ReferralRewardService {
  PublishingReferralRewardService({
    required this.inner,
    required this.publisher,
    this.onPublishError,
  });

  final ReferralRewardService inner;
  final ReferralRewardPublisher publisher;
  final void Function(Object error, StackTrace stack)? onPublishError;

  @override
  Future<ReferralGrant?> handle(
    ReferralEvent event,
    List<ReferralRewardRule> rules,
  ) async {
    final grant = await inner.handle(event, rules);
    if (grant == null) return grant;
    try {
      await publisher.publish(
        ReferralRewarded(
          eventId: event.eventId,
          referrer: event.referrer,
          referee: event.referee,
          trigger: event.trigger,
          kind: grant.kind,
          amount: grant.amount,
          occurredAt: event.occurredAt,
        ),
      );
    } catch (e, s) {
      onPublishError?.call(e, s);
    }
    return grant;
  }
}
