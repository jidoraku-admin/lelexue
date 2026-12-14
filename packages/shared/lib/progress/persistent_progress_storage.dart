import 'package:shared_preferences/shared_preferences.dart';

import 'progress_store.dart';

/// 持久化学科进度存储（S-47-a）：用 shared_preferences 落盘，重启不清空。
/// 键沿用 S-38 的 [ProgressKey.value]（再加固定前缀），学科读写接口不变。
class PersistentProgressStorage implements ProgressStorage {
  PersistentProgressStorage(this._prefs);

  static const keyPrefix = 'lelexue.progress.';

  final SharedPreferences _prefs;

  /// 打开默认存储。
  static Future<PersistentProgressStorage> open() async =>
      PersistentProgressStorage(await SharedPreferences.getInstance());

  String _k(ProgressKey key) => '$keyPrefix${key.value}';

  @override
  Future<String?> read(ProgressKey key) async => _prefs.getString(_k(key));

  @override
  Future<void> write(ProgressKey key, String value) async {
    final ok = await _prefs.setString(_k(key), value);
    if (!ok) throw StateError('进度写入失败：${key.value}');
  }

  @override
  Future<void> remove(ProgressKey key) async {
    await _prefs.remove(_k(key));
  }
}

/// 全应用共用的进度存储持有者。hub 启动时 [install] 持久化实现；
/// 学科入口读取 [current]，未注入时回退进程内存储（测试与独立运行）。
class ProgressStorageHolder {
  ProgressStorageHolder._();

  static ProgressStorage? _installed;
  static final ProgressStorage _fallback = InMemoryProgressStorage();

  static ProgressStorage get current => _installed ?? _fallback;

  static bool get isPersistent => _installed != null;

  static void install(ProgressStorage storage) => _installed = storage;

  /// 仅供测试：恢复未注入状态。
  static void resetForTest() => _installed = null;
}

/// hub 启动时调用：打开持久化存储并注入。
Future<void> installPersistentProgressStorage() async {
  ProgressStorageHolder.install(await PersistentProgressStorage.open());
}
