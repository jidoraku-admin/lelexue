// S-24-a：分享与推荐奖励规则校验与纯判定函数测试（数值均为测试用，非线上配置）。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/referral/referral_reward.dart';

void main() {
  ReferralEvent ev(ReferralTrigger t, {String id = 'e1'}) => ReferralEvent(
      eventId: id,
      referrer: UserId('u1'),
      referee: UserId('u2'),
      trigger: t,
      occurredAt: DateTime.utc(2026, 12, 8));
  final rules = [
    ReferralRewardRule(
        trigger: ReferralTrigger.registered,
        kind: ReferralRewardKind.points,
        amount: 3,
        maxRewardsPerReferrer: 2),
    ReferralRewardRule(
        trigger: ReferralTrigger.paid,
        kind: ReferralRewardKind.durationDays,
        amount: 7),
  ];

  test('按触发类型匹配规则', () {
    final g = evaluateReferralReward(ev(ReferralTrigger.paid), rules,
        alreadyGranted: 0)!;
    expect(g.kind, ReferralRewardKind.durationDays);
    expect(g.amount, 7);
  });

  test('上限：达到上限不奖励，未设上限不限', () {
    final r = ev(ReferralTrigger.registered);
    expect(evaluateReferralReward(r, rules, alreadyGranted: 1), isNotNull);
    expect(evaluateReferralReward(r, rules, alreadyGranted: 2), isNull);
    expect(
        evaluateReferralReward(ev(ReferralTrigger.paid), rules,
            alreadyGranted: 999),
        isNotNull);
  });

  test('无规则：不奖励', () {
    expect(
        evaluateReferralReward(ev(ReferralTrigger.paid), [], alreadyGranted: 0),
        isNull);
  });

  test('非法输入抛 ArgumentError', () {
    expect(
        () => ReferralRewardRule(
            trigger: ReferralTrigger.paid,
            kind: ReferralRewardKind.points,
            amount: 0),
        throwsArgumentError);
    expect(
        () => ReferralEvent(
            eventId: 'x',
            referrer: UserId('u1'),
            referee: UserId('u1'),
            trigger: ReferralTrigger.paid,
            occurredAt: DateTime.utc(2026)),
        throwsArgumentError);
    expect(
        () => evaluateReferralReward(ev(ReferralTrigger.paid), rules,
            alreadyGranted: -1),
        throwsArgumentError);
  });
}
