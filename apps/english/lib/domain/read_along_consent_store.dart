import 'package:shared/read_along/read_along.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 整句跟读的监护人授权记录，存在本机（EN-T-374，决定 0091）。
///
/// 只存「是否授权」和 UTC 时间，不含音频。只有监护人（家长账号）能开启；
/// 未用家长账号登录的调用一律拒绝。关闭任何人都可以。
/// 读取失败按「未授权」处理（宁严不松）。上线前授权文案与保存方式须法务复核。
class ReadAlongConsentStore {
  ReadAlongConsentStore({Future<SharedPreferences> Function()? prefs})
    : _prefs = prefs ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _prefs;

  static String _key(String studentId) => 'read_along_consent.$studentId';

  Future<bool> isGranted(String studentId) async {
    try {
      final p = await _prefs();
      return (p.getString(_key(studentId)) ?? '').isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// 家长授权：[guardianLoggedIn] 必须为 true（已用家长账号登录）。成功返回 true。
  Future<bool> grantByGuardian(
    String studentId, {
    required bool guardianLoggedIn,
    DateTime? at,
  }) async {
    if (!guardianLoggedIn || studentId.trim().isEmpty) return false;
    try {
      final p = await _prefs();
      if ((p.getString(_key(studentId)) ?? '').isEmpty) {
        await p.setString(
          _key(studentId),
          (at ?? DateTime.now()).toUtc().toIso8601String(),
        );
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> revoke(String studentId) async {
    try {
      await (await _prefs()).remove(_key(studentId));
    } catch (_) {}
  }

  /// 供共通 ReadAlongService 使用的授权来源；每次读取时取当前学生。
  ReadAlongConsentSource sourceFor(String? Function() studentIdOf) =>
      _StoreSource(this, studentIdOf);
}

class _StoreSource implements ReadAlongConsentSource {
  _StoreSource(this._store, this._studentIdOf);
  final ReadAlongConsentStore _store;
  final String? Function() _studentIdOf;

  @override
  Future<bool> hasGuardianConsent() async {
    final id = _studentIdOf();
    return id != null && await _store.isGranted(id);
  }
}
