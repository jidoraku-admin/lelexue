import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared/core/stage.dart';
import 'package:shared/core/user_id.dart';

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
    try {
      final m = jsonDecode(res.body) as Map<String, dynamic>;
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
  AuthController(this._client);

  final AuthClient _client;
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
    notifyListeners();
  }

  Future<void> logout() async {
    final s = _session;
    _session = null;
    notifyListeners();
    if (s != null) await _client.logout(s.sessionToken);
  }
}
