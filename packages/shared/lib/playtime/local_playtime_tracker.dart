/// 防沉迷时长本地累计实现（S-37-b）。
///
/// 依据 S-37-a 接口（playtime.dart）与决定 0030 第 7 条：只在本机累计，只用于提醒，
/// 不上报。存储通过 [PlaytimeStore] 注入（平台侧实现持久化），本文件无任何默认数值。
library local_playtime_tracker;

import '../core/core.dart';
import 'playtime.dart';

/// 本地键值存储抽象。平台实现（如 shared_preferences）由接入方提供。
abstract class PlaytimeStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

/// 内存实现，供测试与未接入持久化时使用。
class InMemoryPlaytimeStore implements PlaytimeStore {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async => _data[key] = value;
}

/// 基于 [PlaytimeStore] 的本地累计。按 [UserId] 隔离；本地日 00:00 切分，
/// 跨日的进行中分段按日拆分，各计入各日。
class LocalPlaytimeTracker implements PlaytimeTracker {
  LocalPlaytimeTracker(this._store);

  final PlaytimeStore _store;

  static String _key(UserId u) => 'playtime.v1.${u.value}';

  static String _dayKey(DateTime local) =>
      '${local.year.toString().padLeft(4, '0')}-'
      '${local.month.toString().padLeft(2, '0')}-'
      '${local.day.toString().padLeft(2, '0')}';

  // 存储格式：day|seconds|runningSinceUtcIso（无进行中分段时最后一段为空）。
  Future<_State> _load(UserId u) async {
    final raw = await _store.read(_key(u));
    if (raw == null) return _State('', 0, null);
    final p = raw.split('|');
    if (p.length != 3) return _State('', 0, null); // 损坏数据按无记录处理
    final secs = int.tryParse(p[1]);
    if (secs == null || secs < 0) return _State('', 0, null);
    final since = p[2].isEmpty ? null : DateTime.tryParse(p[2])?.toUtc();
    return _State(p[0], secs, since);
  }

  Future<void> _save(UserId u, _State s) => _store.write(
    _key(u),
    '${s.day}|${s.seconds}|${s.since?.toUtc().toIso8601String() ?? ''}',
  );

  /// 把进行中分段结算到 [now]，按本地日拆分。[keepRunning] 为真时保留进行中标记。
  _State _settle(_State s, DateTime now, {required bool keepRunning}) {
    var day = s.day;
    var secs = s.seconds;
    final since = s.since;
    final nowLocal = now.toLocal();
    final today = _dayKey(nowLocal);
    if (since != null && !now.isBefore(since)) {
      var cursor = since.toLocal();
      if (day != _dayKey(cursor)) {
        day = _dayKey(cursor);
        secs = 0;
      }
      while (_dayKey(cursor) != today) {
        final nextMidnight = DateTime(
          cursor.year,
          cursor.month,
          cursor.day + 1,
        );
        cursor = nextMidnight;
        day = _dayKey(cursor);
        secs = 0;
      }
      secs += nowLocal.difference(cursor).inSeconds;
    }
    if (day != today) {
      day = today;
      secs = 0;
    }
    return _State(day, secs, keepRunning && since != null ? now.toUtc() : null);
  }

  @override
  Future<void> start(UserId userId, DateTime now) async {
    final s = await _load(userId);
    if (s.since != null) return;
    final settled = _settle(s, now, keepRunning: false);
    await _save(userId, _State(settled.day, settled.seconds, now.toUtc()));
  }

  @override
  Future<void> stop(UserId userId, DateTime now) async {
    final s = await _load(userId);
    if (s.since == null) return;
    await _save(userId, _settle(s, now, keepRunning: false));
  }

  @override
  Future<int> usedSeconds(UserId userId, DateTime now) async {
    final s = await _load(userId);
    return _settle(s, now, keepRunning: true).seconds;
  }

  @override
  Future<PlaytimeReminder> reminder(
    UserId userId,
    DateTime now,
    PlaytimeConfig? config,
  ) async {
    if (config == null) return PlaytimeReminder.none;
    return evaluatePlaytime(await usedSeconds(userId, now), config);
  }
}

class _State {
  _State(this.day, this.seconds, this.since);
  final String day;
  final int seconds;
  final DateTime? since;
}
