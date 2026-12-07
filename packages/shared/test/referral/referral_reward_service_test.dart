// S-24-b：奖励发放幂等、上限、入账失败重试测试（数值均为测试用）。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/referral/referral_reward.dart';

class _Sink implements ReferralGrantSink {
  final calls = <String>[];
  bool fail = false;
  @override
  Future<void> credit(
    UserId referrer,
    ReferralGrant grant,
    String eventId,
  ) async {
    if (fail) throw StateError('sink down');
    calls.add(eventId);
  }
}

void main() {
  ReferralEvent ev(String id) => ReferralEvent(
    eventId: id,
    referrer: UserId('u1'),
    referee: UserId('u2'),
    trigger: ReferralTrigger.registered,
    occurredAt: DateTime.utc(2026, 12, 9),
  );
  final rules = [
    ReferralRewardRule(
      trigger: ReferralTrigger.registered,
      kind: ReferralRewardKind.points,
      amount: 3,
      maxRewardsPerReferrer: 2,
    ),
  ];

  late _Sink sink;
  late ReferralRewardServiceImpl svc;
  setUp(() {
    sink = _Sink();
    svc = ReferralRewardServiceImpl(
      ledger: InMemoryReferralLedger(),
      sink: sink,
    );
  });

  test('同一 eventId 重复调用只入账一次，返回首次结果', () async {
    final a = await svc.handle(ev('e1'), rules);
    final b = await svc.handle(ev('e1'), rules);
    expect(a!.amount, 3);
    expect(b!.amount, 3);
    expect(sink.calls, ['e1']);
  });

  test('并发同一 eventId 合并为一次', () async {
    await Future.wait([
      svc.handle(ev('e1'), rules),
      svc.handle(ev('e1'), rules),
    ]);
    expect(sink.calls, ['e1']);
  });

  test('达到上限后不再奖励', () async {
    await svc.handle(ev('e1'), rules);
    await svc.handle(ev('e2'), rules);
    expect(await svc.handle(ev('e3'), rules), isNull);
    expect(sink.calls, ['e1', 'e2']);
  });

  test('规则为空：不奖励也不入账', () async {
    expect(await svc.handle(ev('e1'), []), isNull);
    expect(sink.calls, isEmpty);
  });

  test('入账失败：异常上抛、不记账，重试可成功', () async {
    sink.fail = true;
    await expectLater(svc.handle(ev('e1'), rules), throwsStateError);
    sink.fail = false;
    expect((await svc.handle(ev('e1'), rules))!.amount, 3);
    expect(sink.calls, ['e1']);
  });
}
