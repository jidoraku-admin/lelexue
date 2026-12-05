import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/analytics.dart';

/// 本地待发布队列的最大条数，超出时丢弃最早的事件，防止无限增长。
const analyticsQueueLimit = 1000;

/// 待发布事件队列的存储（每条为一行 JSON）。
abstract class AnalyticsQueueStore {
  Future<List<String>> read();
  Future<void> write(List<String> lines);
}

class SharedPrefsAnalyticsQueue implements AnalyticsQueueStore {
  const SharedPrefsAnalyticsQueue();

  static const _key = 'english.analytics.pending';

  @override
  Future<List<String>> read() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_key) ?? <String>[];
  }

  @override
  Future<void> write(List<String> lines) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, lines);
  }
}

/// 埋点记录器：把事件写入本地待发布队列。
///
/// 埋点失败不得影响学习流程，所以 [track] 永不抛错。
/// 写入串行执行，避免并发时互相覆盖队列。
class AnalyticsRecorder {
  AnalyticsRecorder({AnalyticsQueueStore? store, DateTime Function()? clock})
    : _store = store ?? const SharedPrefsAnalyticsQueue(),
      _clock = clock ?? DateTime.now;

  /// 全局记录器，页面默认使用它；测试可替换。
  static AnalyticsRecorder instance = AnalyticsRecorder();

  final AnalyticsQueueStore _store;
  final DateTime Function() _clock;
  Future<void> _chain = Future<void>.value();

  Future<void> track(
    AnalyticsEventType type, {
    String? unitCode,
    Map<String, Object> props = const {},
  }) {
    _chain = _chain
        .then((_) => _append(type, unitCode, props))
        .catchError((Object _) {});
    return _chain;
  }

  Future<void> _append(
    AnalyticsEventType type,
    String? unitCode,
    Map<String, Object> props,
  ) async {
    final event = AnalyticsEvent(
      type: type,
      occurredAt: _clock(),
      unitCode: unitCode,
      props: props,
    );
    final lines = await _store.read();
    lines.add(jsonEncode(event.toJson()));
    final overflow = lines.length - analyticsQueueLimit;
    if (overflow > 0) lines.removeRange(0, overflow);
    await _store.write(lines);
  }

  /// 移除队列最前面的 [count] 条（上报成功后调用）。与 [track] 串行，不会丢掉上报期间新写入的事件。
  Future<void> dropFirst(int count) {
    if (count <= 0) return _chain;
    _chain = _chain
        .then((_) async {
          final lines = await _store.read();
          final n = count > lines.length ? lines.length : count;
          await _store.write(lines.sublist(n));
        })
        .catchError((Object _) {});
    return _chain;
  }

  /// 读取当前待发布的事件（供上报端使用）。
  Future<List<AnalyticsEvent>> pending() async {
    await _chain;
    final lines = await _store.read();
    return [
      for (final line in lines)
        AnalyticsEvent.fromJson(jsonDecode(line) as Map<String, dynamic>),
    ];
  }
}
