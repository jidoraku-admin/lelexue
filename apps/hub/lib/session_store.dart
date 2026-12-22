import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 已保存的会话：只有令牌与到期时间（决定 0084），不含口令与个人资料。
class StoredSession {
  const StoredSession({required this.sessionToken, this.expiresAt});
  final String sessionToken;
  final String? expiresAt;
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

/// Web 用浏览器本地存储（shared_preferences）。
class PrefsSessionStore implements SessionStore {
  PrefsSessionStore(this._prefs);
  final SharedPreferences _prefs;

  @override
  Future<StoredSession?> load() async {
    final t = _prefs.getString(_kToken);
    if (t == null || t.isEmpty) return null;
    return StoredSession(sessionToken: t, expiresAt: _prefs.getString(_kExpires));
  }

  @override
  Future<void> save(StoredSession s) async {
    await _prefs.setString(_kToken, s.sessionToken);
    if (s.expiresAt != null) {
      await _prefs.setString(_kExpires, s.expiresAt!);
    } else {
      await _prefs.remove(_kExpires);
    }
  }

  @override
  Future<void> clear() async {
    await _prefs.remove(_kToken);
    await _prefs.remove(_kExpires);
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
    return StoredSession(sessionToken: t, expiresAt: await _s.read(key: _kExpires));
  }

  @override
  Future<void> save(StoredSession s) async {
    await _s.write(key: _kToken, value: s.sessionToken);
    if (s.expiresAt != null) {
      await _s.write(key: _kExpires, value: s.expiresAt);
    } else {
      await _s.delete(key: _kExpires);
    }
  }

  @override
  Future<void> clear() async {
    await _s.delete(key: _kToken);
    await _s.delete(key: _kExpires);
  }
}

SessionStore platformSessionStore(SharedPreferences prefs) =>
    kIsWeb ? PrefsSessionStore(prefs) : SecureSessionStore();
