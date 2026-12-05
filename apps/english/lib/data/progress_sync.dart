import 'progress_store.dart';

/// 上传函数：成功正常返回，失败（断网、服务端错误）抛错。
typedef ProgressUploader = Future<void> Function(String unitCode, String json);

/// 恢复联网后的同步重试（WBS 16.2）。
///
/// - 只上传带「待同步」标记的单元；
/// - 上传失败保留标记与本地数据，不丢进度，并按指数退避给出下次重试间隔；
/// - 上传期间若又有新保存，标记保留，下一轮继续上传最新数据。
class ProgressSync {
  ProgressSync({
    required this.uploader,
    this.maxBackoff = const Duration(minutes: 5),
  });

  final ProgressUploader uploader;
  final Duration maxBackoff;
  int _failures = 0;
  bool _running = false;

  int get failures => _failures;

  /// 下次重试前应等待的时间；没有失败时为零。1s、2s、4s… 封顶 [maxBackoff]。
  Duration get nextDelay {
    if (_failures == 0) return Duration.zero;
    final shift = _failures > 20 ? 20 : _failures - 1;
    final d = Duration(seconds: 1 << shift);
    return d > maxBackoff ? maxBackoff : d;
  }

  /// 同步给定单元，返回仍未同步成功的单元代码。不会抛错；并发调用直接返回空。
  Future<List<String>> flush(List<ProgressStore> stores) async {
    if (_running) return const [];
    _running = true;
    final pending = <String>[];
    try {
      for (final store in stores) {
        if (!await store.hasPendingSync()) continue;
        final raw = await store.rawSnapshot();
        if (raw == null) {
          await store.markSyncedIfUnchanged(null);
          continue;
        }
        try {
          await uploader(store.unitCode, raw);
          if (!await store.markSyncedIfUnchanged(raw)) {
            pending.add(store.unitCode);
          }
        } catch (_) {
          pending.add(store.unitCode);
          _failures++;
        }
      }
      if (pending.isEmpty) _failures = 0;
    } finally {
      _running = false;
    }
    return pending;
  }
}
