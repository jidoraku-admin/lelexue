import '../domain/mastery.dart';
import '../domain/progress.dart';
import '../domain/student_identity.dart';

/// 发布函数：把 MasteryChanged 业务字段交给数据平台（由其写入发件箱 D-08 并生成 eventId）。
/// 成功正常返回，失败抛错。
typedef MasteryPublisherSender = Future<void> Function(
  Map<String, Object?> payload,
);

/// 10.4 判定后的发布接入（EN-T-207）。
///
/// 把 [Progress.pendingAchievements] 逐条发出：
/// - 没有 UserId 时不发送，队列原样保留；
/// - 某条发送失败则停止，该条及之后的保留，下次重试（不丢、不乱序）；
/// - 成功的条目从队列移除。重复发送由数据平台消费端去重（D-08）兜底。
class MasteryPublisher {
  MasteryPublisher({required this.identity, required this.sender});

  final StudentIdentity identity;
  final MasteryPublisherSender sender;
  bool _running = false;

  /// 返回本次成功发出的条数。不会抛错；并发调用直接返回 0。
  Future<int> flush(Progress progress) async {
    final userId = identity.userId;
    if (userId == null || userId.trim().isEmpty) return 0;
    if (_running) return 0;
    _running = true;
    var sent = 0;
    try {
      final batch = List<MasteryAchievement>.of(progress.pendingAchievements);
      for (final a in batch) {
        try {
          await sender(masteryChangedPayload(a, userId: userId));
        } catch (_) {
          break;
        }
        progress.pendingAchievements.remove(a);
        sent++;
      }
    } finally {
      _running = false;
    }
    return sent;
  }
}
