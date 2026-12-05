import '../domain/analytics_upload.dart';
import 'analytics_recorder.dart';

/// 一次上报的统计。
class UploadReport {
  const UploadReport({
    required this.sent,
    required this.rejected,
    required this.kept,
  });

  /// 已入库或已重复（从队列移除）。
  final int sent;

  /// 被永久拒绝（从队列移除，不再重试）。
  final int rejected;

  /// 仍留在队列里等下次。
  final int kept;
}

/// 埋点上报端：从本地队列取出事件，逐条送到数据平台。
///
/// - accepted、duplicate、rejected 才移出队列。
/// - 遇到第一条 retry（或传输抛错）就停止，保持事件顺序，剩余留待下次。
/// - 永不抛错：上报失败不得影响学习流程。
class AnalyticsUploader {
  AnalyticsUploader({required this.transport, AnalyticsRecorder? recorder})
    : _recorder = recorder ?? AnalyticsRecorder.instance;

  final AnalyticsTransport transport;
  final AnalyticsRecorder _recorder;
  bool _running = false;

  /// 上报当前队列。[userId] 为空（未登录）时不上报，事件继续留在本地。
  Future<UploadReport> flush(String? userId) async {
    if (_running) return const UploadReport(sent: 0, rejected: 0, kept: 0);
    _running = true;
    try {
      final events = await _recorder.pending();
      if (userId == null || userId.isEmpty) {
        return UploadReport(sent: 0, rejected: 0, kept: events.length);
      }
      var sent = 0;
      var rejected = 0;
      for (final event in events) {
        UploadOutcome outcome;
        try {
          outcome = await transport.send(analyticsPayload(userId, event));
        } catch (_) {
          outcome = UploadOutcome.retry;
        }
        if (outcome == UploadOutcome.retry) break;
        if (outcome == UploadOutcome.rejected) {
          rejected++;
        } else {
          sent++;
        }
      }
      final done = sent + rejected;
      await _recorder.dropFirst(done);
      return UploadReport(
        sent: sent,
        rejected: rejected,
        kept: events.length - done,
      );
    } catch (_) {
      return const UploadReport(sent: 0, rejected: 0, kept: 0);
    } finally {
      _running = false;
    }
  }
}
