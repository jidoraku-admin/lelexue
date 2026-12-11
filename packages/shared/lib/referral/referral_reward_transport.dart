/// S-24-c：奖励事件到数据平台（D-17）的传输适配。
///
/// 对端契约见 services/data-platform 的 ReferralRewardReceiver：
/// POST /api/data-platform/referral/rewards，JSON 载荷
/// eventId、referrerId、refereeId、trigger、kind、amount、occurredAt（UTC ISO-8601）；
/// 200 入库或重复（幂等），400 永久拒绝，503 暂时失败可重投（含法务开关未开）。
library referral_reward_transport;

import 'dart:convert';

import 'referral_reward.dart';

/// 数据平台接收路径，与 D-17 一致。
const String referralRewardIngestPath = '/api/data-platform/referral/rewards';

/// 最小传输抽象：把 JSON 文本 POST 到 [path]，返回 HTTP 状态码。
/// 具体 HTTP 客户端由接入方实现，本包不引入网络依赖。
abstract class ReferralRewardTransport {
  Future<int> post(String path, String jsonBody);
}

/// 数据平台暂时不可用（503 或其他非 2xx/400），调用方可重投。
class ReferralRewardRetryableException implements Exception {
  ReferralRewardRetryableException(this.statusCode);
  final int statusCode;
  @override
  String toString() => 'ReferralRewardRetryableException($statusCode)';
}

/// 数据平台永久拒绝（400）：重投无效，应由接入方记录并告警。
class ReferralRewardRejectedException implements Exception {
  ReferralRewardRejectedException(this.eventId);
  final String eventId;
  @override
  String toString() => 'ReferralRewardRejectedException($eventId)';
}

/// 把 [ReferralRewarded] 转成 D-17 载荷。
Map<String, Object> referralRewardedToJson(ReferralRewarded e) => {
  'eventId': e.eventId,
  'referrerId': e.referrer.value,
  'refereeId': e.referee.value,
  'trigger': e.trigger.name,
  'kind': e.kind.name,
  'amount': e.amount,
  'occurredAt': e.occurredAt.toUtc().toIso8601String(),
};

/// 经 [ReferralRewardTransport] 投递的发布出口。
/// 2xx 视为成功（对端按 eventId 幂等）；400 抛 [ReferralRewardRejectedException]；
/// 其他状态抛 [ReferralRewardRetryableException]。错误由
/// [PublishingReferralRewardService.onPublishError] 接收，不影响发放。
class TransportReferralRewardPublisher implements ReferralRewardPublisher {
  TransportReferralRewardPublisher(this.transport);

  final ReferralRewardTransport transport;

  @override
  Future<void> publish(ReferralRewarded event) async {
    final status = await transport.post(
      referralRewardIngestPath,
      jsonEncode(referralRewardedToJson(event)),
    );
    if (status >= 200 && status < 300) return;
    if (status == 400) throw ReferralRewardRejectedException(event.eventId);
    throw ReferralRewardRetryableException(status);
  }
}
