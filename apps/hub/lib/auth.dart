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

/// 能查询账号数据是否已被删除的客户端（S-74-b，GET /students/{id}/deleted）。
/// 单独成接口，不改 [AuthClient]；[HttpAuthClient] 实现它。网络错误抛 [AuthException]。
abstract class DeletionChecker {
  Future<bool> isDeleted(String userId);
}

/// 账号数据被删除后给用户的提示。
const accountDeletedNotice = '这个账号的数据已按要求删除，本机的学习记录也已清除。需要的话请重新注册。';

class HttpAuthClient implements AuthClient, DeletionChecker {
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
  Future<bool> isDeleted(String userId) async {
    final http.Response res;
    try {
      res = await _client
          .get(Uri.parse('$baseUrl/students/${Uri.encodeComponent(userId)}/deleted'))
          .timeout(timeout);
    } catch (_) {
      throw const AuthException('network');
    }
    // 旧版身份服务没有该接口会返回 404：按「账号没被删」处理（S-81-g2）。
    if (res.statusCode == 404) return false;
    if (res.statusCode != 200) throw const AuthException('network');
    try {
      return (jsonDecode(res.body) as Map)['deleted'] == true;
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
  AuthController(this._client, {SessionStore? store, this.eraseLocalData})
      : _store = store ?? MemorySessionStore();

  /// 账号数据被删除时清除该用户本机数据（S-74-b）；默认不清（测试），main 注入 LocalDataEraser。
  final Future<void> Function(UserId userId)? eraseLocalData;

  /// 下次启动发现账号已被删除时的提示；界面显示后调用 [clearNotice]。
  String? _notice;
  String? get notice => _notice;
  void clearNotice() {
    if (_notice == null) return;
    _notice = null;
    notifyListeners();
  }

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
        userId: s.userId.value,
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
      _session = await _refreshTolerant(saved);
      await _persist();
      notifyListeners();
    } on AuthException catch (e) {
      if (e.code == 'network') return;
      if (e.code == 'invalid_session' && !await _eraseIfDeleted(saved.userId)) {
        return; // 查询没成功：保留令牌与用户编号，下次启动再查，不丢清除机会
      }
      await _clearStore();
    } catch (_) {}
  }

  /// 换发令牌；遇 invalid_session 先重读存储：令牌已被别的标签页换成新的，
  /// 就用新令牌再试一次（只一次）；存储里仍是同一个令牌才算真失效（S-81-k）。
  Future<AuthSession> _refreshTolerant(StoredSession saved) async {
    try {
      return await _client.refresh(saved.sessionToken);
    } on AuthException catch (e) {
      if (e.code != 'invalid_session') rethrow;
      final now = await _store.load();
      if (now == null || now.sessionToken == saved.sessionToken) rethrow;
      return await _client.refresh(now.sessionToken);
    }
  }

  /// 带令牌请求收到 401 后调用（S-81-k）：重读存储，令牌已被别的标签页换新就
  /// 采用并返回新令牌，调用方用它重发一次；存储里仍是 [failedToken] 返回 null（真失效）。
  Future<String?> renewToken(String? failedToken) async {
    StoredSession? now;
    try {
      now = await _store.load();
    } catch (_) {
      return null;
    }
    final s = _session;
    if (now == null || s == null || now.sessionToken == failedToken) return null;
    if (now.sessionToken != s.sessionToken) {
      _session = AuthSession(
        userId: s.userId,
        kind: s.kind,
        sessionToken: now.sessionToken,
        expiresAt: now.expiresAt ?? s.expiresAt,
        stage: s.stage,
      );
      notifyListeners();
    }
    return now.sessionToken;
  }

  /// 标签页重新获得焦点或可见时调用（网页版 storage 变化的等价同步，S-81-k）：
  /// 存储里的令牌与内存不同就采用存储里的。
  Future<void> syncFromStore() async {
    final s = _session;
    if (s == null) return;
    await renewToken(s.sessionToken);
  }

  /// 会话失效时问身份服务账号是否已被删除；是则清除本机数据并留提示。
  /// 返回 false 表示暂时无法确认（网络），调用方应保留已存会话以便下次再查。
  Future<bool> _eraseIfDeleted(String? userId) async {
    final client = _client;
    final erase = eraseLocalData;
    if (userId == null || erase == null || client is! DeletionChecker) return true;
    try {
      if (await (client as DeletionChecker).isDeleted(userId)) {
        await erase(UserId(userId));
        _notice = accountDeletedNotice;
        notifyListeners();
      }
      return true;
    } catch (_) {
      return false;
    }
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
