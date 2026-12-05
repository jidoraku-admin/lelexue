// 埋点上报（WBS 20.4）。纯领域定义：把本地队列里的事件转成接收端需要的格式。
//
// 接收端（services/data-platform 的 JdbcAnalyticsIngest，D-22a）按 eventId 去重，
// 要求每条事件带 eventId、userId、subject。同一事件重投必须得到同一个 eventId，
// 所以 eventId 由 userId 与事件内容确定性生成，不用随机数。

import 'dart:convert';

import 'analytics.dart';

/// 接收端对 eventId 的长度上限。
const analyticsEventIdMaxLength = 64;

/// 英语的科目标识。
const analyticsSubject = 'english';

/// 一次传输的结果。
enum UploadOutcome {
  /// 首次入库。
  accepted,

  /// 接收端已有这条事件（重投），视同成功。
  duplicate,

  /// 接收端永久拒绝（如类型或属性不在其白名单内），重试没有意义。
  rejected,

  /// 暂时失败（网络、服务不可用），保留在队列里下次再发。
  retry,
}

/// 传输层：把一条事件送到数据平台。具体实现（HTTP）在入口落地后接入。
abstract class AnalyticsTransport {
  Future<UploadOutcome> send(Map<String, Object?> payload);
}

/// 64 位 FNV-1a 哈希，输出 16 位十六进制。只用于生成稳定的事件编号，不用于安全目的。
String stableHash(String text) {
  var h = BigInt.parse('cbf29ce484222325', radix: 16);
  final prime = BigInt.parse('100000001b3', radix: 16);
  final mask = (BigInt.one << 64) - BigInt.one;
  for (final b in utf8.encode(text)) {
    h = ((h ^ BigInt.from(b)) * prime) & mask;
  }
  return h.toRadixString(16).padLeft(16, '0');
}

/// 同一用户、同一条事件内容永远得到同一个 eventId。
String analyticsEventId(String userId, AnalyticsEvent event) {
  final id = 'en-$userId-${stableHash(jsonEncode(event.toJson()))}';
  if (id.length > analyticsEventIdMaxLength) {
    throw ArgumentError('eventId 超过 $analyticsEventIdMaxLength 个字符，userId 过长');
  }
  return id;
}

/// 接收端需要的载荷：事件本身加上 eventId、userId、subject。
Map<String, Object?> analyticsPayload(String userId, AnalyticsEvent event) => {
  'eventId': analyticsEventId(userId, event),
  'userId': userId,
  'subject': analyticsSubject,
  ...event.toJson(),
};
