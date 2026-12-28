import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 已保存的会话：只有令牌与到期时间（决定 0084），不含口令与个人资料。
class StoredSession {
  const StoredSession({required this.sessionToken, this.expiresAt, this.userId});
  final String sessionToken;
  final String? expiresAt;

  /// 登录用户编号（不透明编号，不是姓名）；账号被删除后用它清除本机数据（S-74-b）。
  final String? userId;
}

abstract class SessionStore {
  Future<StoredSession?> load();
  Future<void> save(StoredSession session);
  Future<void> clear();
}

/// 进程内存放（测试与默认）。
class MemorySessionStore implements SessionStore {
  StoredSession? value;
  @override
  Future<StoredSession?> load() async => value;
  @override
  Future<void> save(StoredSession session) async => value = session;
  @override
  Future<void> clear() async => value = null;
}

const _kToken = 'lelexue.session.token';
const _kExpires = 'lelexue.session.expiresAt';
const _kUserId = 'lelexue.session.userId';

/// Web 用浏览器本地存储（shared_preferences）。
class PrefsSessionStore implements SessionStore {
  PrefsSessionStore(this._prefs);
  final SharedPreferences _prefs;

  @override
  Future<StoredSession?> load() async {
    // 别的标签页可能刚换发了令牌：每次读之前同步浏览器存储的最新值（S-81-k）。
    try {
      await _prefs.reload();
    } catch (_) {}
    final t = _prefs.getString(_kToken);
    if (t == null || t.isEmpty) return null;
    return StoredSession(
      sessionToken: t,
      expiresAt: _prefs.getString(_kExpires),
      userId: _prefs.getString(_kUserId),
    );
  }

  @override
  Future<void> save(StoredSession s) async {
    await _prefs.setString(_kToken, s.sessionToken);
    if (s.expiresAt != null) {
      await _prefs.setString(_kExpires, s.expiresAt!);
    } else {
      await _prefs.remove(_kExpires);
    }
    if (s.userId != null) {
      await _prefs.setString(_kUserId, s.userId!);
    } else {
      await _prefs.remove(_kUserId);
    }
  }

  @override
  Future<void> clear() async {
    await _prefs.remove(_kToken);
    await _prefs.remove(_kExpires);
    await _prefs.remove(_kUserId);
  }
}

/// Android、iOS 用系统安全存储（Keychain、Keystore）。
class SecureSessionStore implements SessionStore {
  SecureSessionStore([FlutterSecureStorage? storage])
      : _s = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _s;

  @override
  Future<StoredSession?> load() async {
    final t = await _s.read(key: _kToken);
    if (t == null || t.isEmpty) return null;
    return StoredSession(
      sessionToken: t,
      expiresAt: await _s.read(key: _kExpires),
      userId: await _s.read(key: _kUserId),
    );
  }

  @override
  Future<void> save(StoredSession s) async {
    await _s.write(key: _kToken, value: s.sessionToken);
    if (s.expiresAt != null) {
      await _s.write(key: _kExpires, value: s.expiresAt);
    } else {
      await _s.delete(key: _kExpires);
    }
    if (s.userId != null) {
      await _s.write(key: _kUserId, value: s.userId);
    } else {
      await _s.delete(key: _kUserId);
    }
  }

  @override
  Future<void> clear() async {
    await _s.delete(key: _kToken);
    await _s.delete(key: _kExpires);
    await _s.delete(key: _kUserId);
  }
}

SessionStore platformSessionStore(SharedPreferences prefs) =>
    kIsWeb ? PrefsSessionStore(prefs) : SecureSessionStore();
