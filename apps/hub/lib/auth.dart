import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared/core/stage.dart';
import 'package:shared/core/user_id.dart';

import 'session_store.dart';

/// 解析响应中的 stage；缺失或未知值按 null 处理，学科回落到起步学段（0007）。
Stage? _parseStage(Object? raw) {
  if (raw is! String) return null;
  try {
    return Stage.fromWire(raw);
  } on ArgumentError {
    return null;
  }
}

/// 登录结果角色（身份服务 login 响应的 kind，identity.md §9.7）。
enum AuthKind { parent, student }

/// 登录会话：只保留 UserId、角色与会话令牌（不保存口令）。
class AuthSession {
  const AuthSession({
    required this.userId,
    required this.kind,
    required this.sessionToken,
    this.expiresAt,
    this.stage,
  });

  final UserId userId;
  final AuthKind kind;
  final String sessionToken;
  final String? expiresAt;

  /// 学生学段（身份服务 login 响应的 stage，S-19-c）；家长、未设置或未知值为 null。
  final Stage? stage;
}

/// 登录失败。code 取身份服务错误码：invalid_credentials / locked / bad_request，
/// 网络问题为 network。
class AuthException implements Exception {
  const AuthException(this.code);
  final String code;

  String get message => switch (code) {
    'invalid_credentials' => '登录名或口令不对',
    'locked' => '失败次数太多，请 15 分钟后再试',
    'bad_request' => '请填写登录名和口令',
    'consent_withdrawn' => '已撤回同意，进度只保存在本机，不会上传',
    _ => '网络不通，请稍后再试',
  };

  @override
  String toString() => 'AuthException($code)';
}

/// 身份服务登录客户端（POST /login、POST /sessions/logout）。
abstract class AuthClient {
  Future<AuthSession> login({
    required String type,
    required String loginName,
    required String password,
  });

  Future<void> logout(String sessionToken);

  /// 用旧令牌换新令牌（POST /sessions/refresh，决定 0084）；失败抛 [AuthException]。
  Future<AuthSession> refresh(String sessionToken);
}

class HttpAuthClient implements AuthClient {
  HttpAuthClient({
    required this.baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 15),
  }) : _client = client ?? http.Client();

  /// 登录请求超时（S-57-a）；超时按网络错误处理。
  final Duration timeout;

  /// 例如 `/api/identity`。
  final String baseUrl;
  final http.Client _client;

  @override
  Future<AuthSession> login({
    required String type,
    required String loginName,
    required String password,
  }) async {
    final http.Response res;
    try {
      res = await _client
          .post(
            Uri.parse('$baseUrl/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'type': type,
              'loginName': loginName,
              'password': password,
            }),
          )
          .timeout(timeout);
    } catch (_) {
      throw const AuthException('network');
    }
    if (res.statusCode != 200) {
      var code = 'network';
      try {
        code = (jsonDecode(res.body) as Map)['error'] as String? ?? code;
      } catch (_) {}
      throw AuthException(code);
    }
    return _parseSession(res.body);
  }

  AuthSession _parseSession(String body) {
    try {
      final m = jsonDecode(body) as Map<String, dynamic>;
      return AuthSession(
        userId: UserId(m['userId'] as String),
        kind: m['kind'] == 'PARENT' ? AuthKind.parent : AuthKind.student,
        sessionToken: m['sessionToken'] as String,
        expiresAt: m['expiresAt'] as String?,
        stage: _parseStage(m['stage']),
      );
    } catch (_) {
      throw const AuthException('network');
    }
  }

  @override
  Future<AuthSession> refresh(String sessionToken) async {
    final http.Response res;
    try {
      res = await _client
          .post(
            Uri.parse('$baseUrl/sessions/refresh'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'sessionToken': sessionToken}),
          )
          .timeout(timeout);
    } catch (_) {
      throw const AuthException('network');
    }
    if (res.statusCode != 200) {
      throw AuthException(res.statusCode == 401 ? 'invalid_session' : 'network');
    }
    return _parseSession(res.body);
  }

  @override
  Future<void> logout(String sessionToken) async {
    try {
      await _client.post(
        Uri.parse('$baseUrl/sessions/logout'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'sessionToken': sessionToken}),
      );
    } catch (_) {
      // 登出幂等；网络失败时本地照常退出，令牌到期自动失效。
    }
  }
}

/// hub 的登录状态。未登录时 [session] 为 null。
class AuthController extends ChangeNotifier {
  AuthController(this._client, {SessionStore? store})
      : _store = store ?? MemorySessionStore();

  final AuthClient _client;
  final SessionStore _store;
  AuthSession? _session;

  AuthSession? get session => _session;
  UserId? get userId => _session?.userId;
  Stage? get stage => _session?.stage;
  bool get isLoggedIn => _session != null;

  Future<void> login({
    required String type,
    required String loginName,
    required String password,
  }) async {
    _session = await _client.login(
      type: type,
      loginName: loginName.trim(),
      password: password,
    );
    await _persist();
    notifyListeners();
  }

  Future<void> _persist() async {
    final s = _session;
    if (s == null) return;
    try {
      await _store.save(StoredSession(
        sessionToken: s.sessionToken,
        expiresAt: s.expiresAt,
      ));
    } catch (_) {
      // 保存失败只影响刷新后保持登录，不影响本次登录；不记录令牌。
    }
  }

  /// 启动时恢复登录（决定 0084）：读已保存的令牌，用 refresh 换新令牌；
  /// 没有、已过期或失败都回到未登录并清除。网络错误同样回到未登录但保留令牌，下次启动再试。
  Future<void> restore({DateTime? now}) async {
    StoredSession? saved;
    try {
      saved = await _store.load();
    } catch (_) {
      return;
    }
    if (saved == null) return;
    final exp = saved.expiresAt == null ? null : DateTime.tryParse(saved.expiresAt!);
    if (exp != null && !exp.isAfter(now ?? DateTime.now())) {
      await _clearStore();
      return;
    }
    try {
      _session = await _client.refresh(saved.sessionToken);
      await _persist();
      notifyListeners();
    } on AuthException catch (e) {
      if (e.code != 'network') await _clearStore();
    } catch (_) {}
  }

  Future<void> _clearStore() async {
    try {
      await _store.clear();
    } catch (_) {}
  }

  Future<void> logout() async {
    final s = _session;
    _session = null;
    await _clearStore();
    notifyListeners();
    if (s != null) await _client.logout(s.sessionToken);
  }
}
