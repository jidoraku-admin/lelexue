// S-24-d：奖励发放与幂等边界测试（数值均为测试用，非产品口径）。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/referral/referral_reward.dart';

class _Sink implements ReferralGrantSink {
  final calls = <String>[];
  @override
  Future<void> credit(UserId r, ReferralGrant g, String id) async {
    calls.add('${r.value}:$id');
  }
}

ReferralEvent _ev(
  String id, {
  String referrer = 'u1',
  ReferralTrigger t = ReferralTrigger.registered,
}) => ReferralEvent(
  eventId: id,
  referrer: UserId(referrer),
  referee: UserId('ref-$id'),
  trigger: t,
  occurredAt: DateTime.utc(2026, 12, 10),
);

ReferralRewardRule _rule(ReferralTrigger t, {int? cap, int amount = 2}) =>
    ReferralRewardRule(
      trigger: t,
      kind: ReferralRewardKind.points,
      amount: amount,
      maxRewardsPerReferrer: cap,
    );

void main() {
  late _Sink sink;
  late ReferralRewardServiceImpl svc;
  setUp(() {
    sink = _Sink();
    svc = ReferralRewardServiceImpl(
      ledger: InMemoryReferralLedger(),
      sink: sink,
    );
  });

  test('上限边界：第 cap 次奖励、第 cap+1 次不奖励且不入账', () async {
    final rules = [_rule(ReferralTrigger.registered, cap: 2)];
    expect(await svc.handle(_ev('a'), rules), isNotNull);
    expect(await svc.handle(_ev('b'), rules), isNotNull);
    expect(await svc.handle(_ev('c'), rules), isNull);
    expect(sink.calls, ['u1:a', 'u1:b']);
  });

  test('上限按推荐人、按触发类型分别计数', () async {
    final rules = [
      _rule(ReferralTrigger.registered, cap: 1),
      _rule(ReferralTrigger.paid, cap: 1),
    ];
    expect(await svc.handle(_ev('a'), rules), isNotNull);
    expect(await svc.handle(_ev('b', referrer: 'u9'), rules), isNotNull);
    expect(
      await svc.handle(_ev('c', t: ReferralTrigger.paid), rules),
      isNotNull,
    );
    expect(await svc.handle(_ev('d'), rules), isNull);
    expect(sink.calls.length, 3);
  });

  test('未奖励的事件也被记账：之后规则变化重放同一 eventId 结果不变', () async {
    final capped = [_rule(ReferralTrigger.registered, cap: 1)];
    await svc.handle(_ev('a'), capped);
    expect(await svc.handle(_ev('b'), capped), isNull);
    final loose = [_rule(ReferralTrigger.registered)];
    expect(await svc.handle(_ev('b'), loose), isNull);
    expect(sink.calls, ['u1:a']);
  });

  test('规则为空不记账：补上规则后同一 eventId 可发放', () async {
    expect(await svc.handle(_ev('a'), []), isNull);
    final g = await svc.handle(_ev('a'), [_rule(ReferralTrigger.registered)]);
    expect(g!.amount, 2);
    expect(sink.calls, ['u1:a']);
  });

  test('已发放事件重放：规则数值变化不影响首次结果', () async {
    await svc.handle(_ev('a'), [_rule(ReferralTrigger.registered, amount: 2)]);
    final again = await svc.handle(_ev('a'), [
      _rule(ReferralTrigger.registered, amount: 9),
    ]);
    expect(again!.amount, 2);
    expect(sink.calls.length, 1);
  });

  test('规则无匹配触发类型：不奖励', () async {
    final g = await svc.handle(_ev('a'), [_rule(ReferralTrigger.paid)]);
    expect(g, isNull);
    expect(sink.calls, isEmpty);
  });

  test('非法输入：空 eventId、自我推荐、非正数额、非正上限', () {
    expect(() => _ev(''), throwsArgumentError);
    expect(
      () => ReferralEvent(
        eventId: 'x',
        referrer: UserId('u1'),
        referee: UserId('u1'),
        trigger: ReferralTrigger.paid,
        occurredAt: DateTime.utc(2026, 12, 10),
      ),
      throwsArgumentError,
    );
    expect(() => _rule(ReferralTrigger.paid, amount: 0), throwsArgumentError);
    expect(() => _rule(ReferralTrigger.paid, cap: 0), throwsArgumentError);
  });

  test('ReferralRewarded：非 UTC 时间、非正数额、空 id 被拒绝', () {
    ReferralRewarded mk({String id = 'a', int amount = 1, DateTime? at}) =>
        ReferralRewarded(
          eventId: id,
          referrer: UserId('u1'),
          referee: UserId('u2'),
          trigger: ReferralTrigger.paid,
          kind: ReferralRewardKind.durationDays,
          amount: amount,
          occurredAt: at ?? DateTime.utc(2026, 12, 10),
        );
    expect(() => mk(id: ''), throwsArgumentError);
    expect(() => mk(amount: 0), throwsArgumentError);
    expect(() => mk(at: DateTime(2026, 12, 10)), throwsArgumentError);
    expect(mk().amount, 1);
  });
}
