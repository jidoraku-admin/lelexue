// 语文掌握事件发布端（CH-15-e，对接数据平台 D-18b）。
//
// 把 ChineseMastery 判定出的新星级转成 MasteryChanged 业务字段，交数据平台发布
// （由其写入发件箱并生成 eventId）。不生成 eventId；队列先进先出，失败即停、保留重试，
// 同一知识点同一星级只入队一次，重复由数据平台按业务唯一键去重。
import 'package:shared/core/core.dart';

/// 发布函数：成功正常返回，失败抛错。
typedef MasteryPublisherSender = Future<void> Function(
  Map<String, Object?> payload,
);

/// 组装 MasteryChanged 业务字段（不含 eventId）。
Map<String, Object?> chineseMasteryPayload({
  required UserId userId,
  required String knowledgePointId,
  required int level,
  required DateTime achievedAt,
}) =>
    <String, Object?>{
      'userId': userId.value,
      'subject': SubjectCode.chinese.wireName,
      'knowledgePointId': knowledgePointId,
      'level': level,
      'achievedAt': achievedAt.toUtc().toIso8601String(),
    };

class _Pending {
  _Pending(this.knowledgePointId, this.level, this.achievedAt);
  final String knowledgePointId;
  final int level;
  final DateTime achievedAt;
  String get key => '$knowledgePointId#$level';
}

class ChineseMasteryPublisher {
  ChineseMasteryPublisher({
    required this.userId,
    required this.sender,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final UserId userId;
  final MasteryPublisherSender sender;
  final DateTime Function() _now;
  final List<_Pending> _queue = [];
  final Set<String> _seen = {};
  bool _running = false;

  /// 待发送条数。
  int get pendingCount => _queue.length;

  /// 把某知识点本次新达到的星级（来自 MasteryUpdate.newStars）入队；
  /// 同一知识点同一星级只入队一次。
  void enqueue(String knowledgePointId, Iterable<int> newStars) {
    final at = _now().toUtc();
    for (final level in newStars) {
      final p = _Pending(knowledgePointId, level, at);
      if (_seen.add(p.key)) _queue.add(p);
    }
  }

  /// 依次发出队列；某条失败即停，该条及之后保留。返回本次成功条数，不抛错；并发调用返回 0。
  Future<int> flush() async {
    if (_running) return 0;
    _running = true;
    var sent = 0;
    try {
      while (_queue.isNotEmpty) {
        final p = _queue.first;
        try {
          await sender(chineseMasteryPayload(
              userId: userId,
              knowledgePointId: p.knowledgePointId,
              level: p.level,
              achievedAt: p.achievedAt));
        } catch (_) {
          break;
        }
        _queue.removeAt(0);
        sent++;
      }
    } finally {
      _running = false;
    }
    return sent;
  }
}
