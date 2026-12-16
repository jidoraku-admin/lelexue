// 数学掌握事件发布端（MA-26，D-18a）。
//
// 把 [MasteryDraft] 转成 MasteryChanged 业务字段，交数据平台发布（由其写入发件箱并生成 eventId）。
// 不生成 eventId；队列按先进先出，失败即停、保留重试，重复由数据平台去重。
import 'package:shared/core/core.dart';

import 'mastery_tracker.dart';

/// 发布函数：成功正常返回，失败抛错。
typedef MasteryPublisherSender = Future<void> Function(
  Map<String, Object?> payload,
);

/// 组装 MasteryChanged 业务字段（不含 eventId）。
Map<String, Object?> masteryChangedPayload(
  MasteryDraft d, {
  required UserId userId,
  required DateTime achievedAt,
}) => <String, Object?>{
  'userId': userId.value,
  'subject': d.subject.wireName,
  'knowledgePointId': d.knowledgePointId,
  'level': d.level,
  'achievedAt': achievedAt.toUtc().toIso8601String(),
};

class _Pending {
  _Pending(this.draft, this.achievedAt);
  final MasteryDraft draft;
  final DateTime achievedAt;
  String get key => '${draft.knowledgePointId}#${draft.level}';
}

class MasteryPublisher {
  MasteryPublisher({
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

  /// 加入队列；同一知识点同一级别只入队一次。
  void enqueue(Iterable<MasteryDraft> drafts) {
    final at = _now().toUtc();
    for (final d in drafts) {
      final p = _Pending(d, at);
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
          await sender(
            masteryChangedPayload(
              p.draft,
              userId: userId,
              achievedAt: p.achievedAt,
            ),
          );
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
