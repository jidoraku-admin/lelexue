// S-24-c：奖励事件传输适配测试（载荷与 D-17 接收契约对齐）。
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/referral/referral_reward.dart';
import 'package:shared/referral/referral_reward_transport.dart';

class _T implements ReferralRewardTransport {
  _T(this.status);
  final int status;
  final paths = <String>[];
  final bodies = <String>[];
  @override
  Future<int> post(String path, String jsonBody) async {
    paths.add(path);
    bodies.add(jsonBody);
    return status;
  }
}

class _Inner implements ReferralRewardService {
  @override
  Future<ReferralGrant?> handle(
    ReferralEvent event,
    List<ReferralRewardRule> rules,
  ) async => const ReferralGrant(ReferralRewardKind.durationDays, 3);
}

ReferralRewarded _ev() => ReferralRewarded(
  eventId: 'e1',
  referrer: UserId('u1'),
  referee: UserId('u2'),
  trigger: ReferralTrigger.paid,
  kind: ReferralRewardKind.durationDays,
  amount: 3,
  occurredAt: DateTime.utc(2026, 12, 11, 1, 2, 3),
);

void main() {
  test('载荷字段与 D-17 接收端一致', () async {
    final t = _T(200);
    await TransportReferralRewardPublisher(t).publish(_ev());
    expect(t.paths.single, '/api/data-platform/referral/rewards');
    final m = jsonDecode(t.bodies.single) as Map<String, dynamic>;
    expect(m, {
      'eventId': 'e1',
      'referrerId': 'u1',
      'refereeId': 'u2',
      'trigger': 'paid',
      'kind': 'durationDays',
      'amount': 3,
      'occurredAt': '2026-12-11T01:02:03.000Z',
    });
  });

  test('400 永久拒绝，503 可重投', () async {
    await expectLater(
      TransportReferralRewardPublisher(_T(400)).publish(_ev()),
      throwsA(isA<ReferralRewardRejectedException>()),
    );
    await expectLater(
      TransportReferralRewardPublisher(_T(503)).publish(_ev()),
      throwsA(
        isA<ReferralRewardRetryableException>().having(
          (e) => e.statusCode,
          'statusCode',
          503,
        ),
      ),
    );
  });

  test('发布失败不影响发放，错误交给 onPublishError', () async {
    final errors = <Object>[];
    final svc = PublishingReferralRewardService(
      inner: _Inner(),
      publisher: TransportReferralRewardPublisher(_T(503)),
      onPublishError: (e, s) => errors.add(e),
    );
    final g = await svc.handle(
      ReferralEvent(
        eventId: 'e1',
        referrer: UserId('u1'),
        referee: UserId('u2'),
        trigger: ReferralTrigger.paid,
        occurredAt: DateTime.utc(2026, 12, 11),
      ),
      const [],
    );
    expect(g, isNotNull);
    expect(errors.single, isA<ReferralRewardRetryableException>());
  });
}
