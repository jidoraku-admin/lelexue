// S-24-c：奖励事件发布测试（数值均为测试用）。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/referral/referral_reward.dart';

class _Sink implements ReferralGrantSink {
  @override
  Future<void> credit(UserId r, ReferralGrant g, String id) async {}
}

class _Pub implements ReferralRewardPublisher {
  final events = <ReferralRewarded>[];
  bool fail = false;
  @override
  Future<void> publish(ReferralRewarded e) async {
    if (fail) throw StateError('bus down');
    events.add(e);
  }
}

void main() {
  ReferralEvent ev(String id, ReferralTrigger t) => ReferralEvent(
    eventId: id,
    referrer: UserId('u1'),
    referee: UserId('u2'),
    trigger: t,
    occurredAt: DateTime.utc(2026, 12, 10),
  );
  final rules = [
    ReferralRewardRule(
      trigger: ReferralTrigger.registered,
      kind: ReferralRewardKind.points,
      amount: 3,
    ),
  ];
  late _Pub pub;
  late List<Object> errors;
  late PublishingReferralRewardService svc;
  setUp(() {
    pub = _Pub();
    errors = [];
    svc = PublishingReferralRewardService(
      inner: ReferralRewardServiceImpl(
        ledger: InMemoryReferralLedger(),
        sink: _Sink(),
      ),
      publisher: pub,
      onPublishError: (e, s) => errors.add(e),
    );
  });

  test('发放后发布事件，字段与发放一致', () async {
    final g = await svc.handle(ev('e1', ReferralTrigger.registered), rules);
    expect(g!.amount, 3);
    expect(pub.events.single.eventId, 'e1');
    expect(pub.events.single.kind, ReferralRewardKind.points);
    expect(pub.events.single.amount, 3);
  });

  test('未奖励不发布', () async {
    final g = await svc.handle(ev('e2', ReferralTrigger.paid), rules);
    expect(g, isNull);
    expect(pub.events, isEmpty);
  });

  test('发布失败不影响发放，错误回调；重试后重新发布且 eventId 不变', () async {
    pub.fail = true;
    final g = await svc.handle(ev('e3', ReferralTrigger.registered), rules);
    expect(g!.amount, 3);
    expect(errors, hasLength(1));
    pub.fail = false;
    await svc.handle(ev('e3', ReferralTrigger.registered), rules);
    expect(pub.events.single.eventId, 'e3');
  });

  test('ReferralRewarded 校验', () {
    expect(
      () => ReferralRewarded(
        eventId: 'x',
        referrer: UserId('a'),
        referee: UserId('b'),
        trigger: ReferralTrigger.paid,
        kind: ReferralRewardKind.points,
        amount: 0,
        occurredAt: DateTime.utc(2026),
      ),
      throwsArgumentError,
    );
  });
}
