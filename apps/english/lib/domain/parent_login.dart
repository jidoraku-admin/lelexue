import 'student_identity.dart';

/// 家长登录接入（WBS 17.1，英语-87，#889）。
///
/// 依据：identity.md §9.1 凭证规则、§9.7 `POST /login` 契约。
/// 英语只做客户端：校验输入、调用传输层、把结果映射成错误码与 UserId。
/// 不保存口令；失败信息不区分「账号不存在」与「口令错误」。

/// 登录失败原因，对应 identity.md §9.7 错误码。
enum LoginError { invalidCredentials, locked, badRequest, network }

/// 登录成功结果：只带 userId 与角色。
class LoginSuccess {
  const LoginSuccess({
    required this.userId,
    required this.kind,
    this.sessionToken,
    this.expiresAt,
    this.mustChangePassword = false,
  });
  final String userId;
  final String kind; // PARENT 或 STUDENT
  final String? sessionToken; // S-31-a：会话令牌，只放内存
  final String? expiresAt;
  final bool mustChangePassword; // 服务端要求先改口令
}

/// 传输层响应（HTTP 状态码 + 响应体里的 error 字段）。
class LoginResponse {
  const LoginResponse({
    required this.status,
    this.userId,
    this.kind,
    this.error,
    this.sessionToken,
    this.expiresAt,
    this.mustChangePassword = false,
  });
  final int status;
  final String? userId;
  final String? kind;
  final String? sessionToken;
  final String? expiresAt;
  final String? error;
  final bool mustChangePassword;
}

/// 传输层：真实实现 POST /login，测试用假实现。网络异常抛出任意异常。
typedef LoginTransport = Future<LoginResponse> Function(
  String loginName,
  String password,
);

/// 登出传输层：POST /sessions/logout，幂等；失败由调用方忽略（本地已清除）。
typedef LogoutTransport = Future<void> Function(String sessionToken);

/// 刷新传输层：POST /sessions/refresh，轮换令牌，响应与 login 同形。
typedef RefreshTransport = Future<LoginResponse> Function(String sessionToken);

/// 改口令传输层：POST /accounts/{userId}/password，返回状态码与 error 字段。
/// keepSessionToken 保留当前会话，服务端撤销其他会话。
typedef ChangePasswordTransport = Future<ChangePasswordResponse> Function(
  String userId,
  String oldPassword,
  String newPassword,
  String keepSessionToken,
);

class ChangePasswordResponse {
  const ChangePasswordResponse(this.status, [this.error]);
  final int status;
  final String? error;
}

/// 改口令失败原因。
enum ChangePasswordError {
  notSignedIn,
  invalidNewPassword,
  invalidCredentials,
  locked,
  network,
}

/// 登录结果：成功或失败二选一。
class LoginOutcome {
  const LoginOutcome.success(LoginSuccess this.success) : error = null;
  const LoginOutcome.failure(LoginError this.error) : success = null;
  final LoginSuccess? success;
  final LoginError? error;
  bool get ok => success != null;
}

/// 家长账号：6–20 位小写字母与数字，至少含一个字母（§9.1）。
final RegExp _parentName = RegExp(r'^[a-z0-9]{6,20}$');

/// 小写规范化，与服务端 normalise 一致。
String normaliseLoginName(String raw) => raw.trim().toLowerCase();

bool isParentLoginName(String raw) {
  final n = normaliseLoginName(raw);
  return _parentName.hasMatch(n) && RegExp('[a-z]').hasMatch(n);
}

/// 口令：8–32 位，且不得与账号相同（§9.1）。
bool isParentPassword(String password, String loginName) =>
    password.length >= 8 &&
    password.length <= 32 &&
    password != normaliseLoginName(loginName);

/// 家长登录控制器：同时作为 [StudentIdentity] 的来源，英语其余代码只读 userId。
class ParentLoginController implements StudentIdentity {
  ParentLoginController(
    this._transport, {
    LogoutTransport? logoutTransport,
    RefreshTransport? refreshTransport,
    ChangePasswordTransport? changePasswordTransport,
  }) : _changePasswordTransport =
           changePasswordTransport, // ignore: prefer_initializing_formals
       _logoutTransport =
           logoutTransport, // ignore: prefer_initializing_formals
       _refreshTransport =
           refreshTransport; // ignore: prefer_initializing_formals

  final LoginTransport _transport;
  final LogoutTransport? _logoutTransport;
  final RefreshTransport? _refreshTransport;
  final ChangePasswordTransport? _changePasswordTransport;
  String? _userId;
  String? _sessionToken;
  bool _mustChangePassword = false;

  /// 服务端要求先改口令时为 true；界面据此引导，客户端不自行改写。
  bool get mustChangePassword => _mustChangePassword;

  /// 会话令牌，仅内存持有，不落盘、不写日志。
  String? get sessionToken => _sessionToken;

  @override
  String? get userId => _userId;

  bool get signedIn => _userId != null;

  Future<LoginOutcome> login(String loginName, String password) async {
    // 本地格式不对就不发请求，也不暗示账号是否存在。
    if (!isParentLoginName(loginName) ||
        !isParentPassword(password, loginName)) {
      return const LoginOutcome.failure(LoginError.invalidCredentials);
    }
    final LoginResponse r;
    try {
      r = await _transport(normaliseLoginName(loginName), password);
    } catch (_) {
      return const LoginOutcome.failure(LoginError.network);
    }
    if (r.status == 200 && r.userId != null && r.kind == 'PARENT') {
      _userId = r.userId;
      _sessionToken = r.sessionToken;
      _mustChangePassword = r.mustChangePassword;
      return LoginOutcome.success(
        LoginSuccess(
          userId: r.userId!,
          kind: r.kind!,
          sessionToken: r.sessionToken,
          expiresAt: r.expiresAt,
          mustChangePassword: r.mustChangePassword,
        ),
      );
    }
    // 角色不符（学生账号走了家长入口）按凭证无效处理，不暴露账号类型。
    if (r.status == 200) {
      return const LoginOutcome.failure(LoginError.invalidCredentials);
    }
    return LoginOutcome.failure(switch (r.error) {
      'locked' => LoginError.locked,
      'bad_request' => LoginError.badRequest,
      _ => LoginError.invalidCredentials,
    });
  }

  /// 先清本地状态，再尽力通知服务端撤销令牌（identity.md §9.7，幂等）。
  /// 网络失败不影响本地登出；令牌过期后服务端同样失效。
  void logout() {
    final token = _sessionToken;
    _userId = null;
    _sessionToken = null;
    _mustChangePassword = false;
    final t = _logoutTransport;
    if (token != null && t != null) {
      t(token).catchError((Object _) {});
    }
  }

  /// 刷新会话令牌（identity.md §9.7，旧令牌作废）。
  /// 令牌无效（401）按已过期处理：清本地状态并返回 false，需重新登录；
  /// 网络失败保留现有会话，返回 false，稍后可重试。
  Future<bool> refresh() async {
    final token = _sessionToken;
    final t = _refreshTransport;
    if (token == null || t == null) return false;
    final LoginResponse r;
    try {
      r = await t(token);
    } catch (_) {
      return false;
    }
    if (r.status == 200 &&
        r.userId == _userId &&
        r.kind == 'PARENT' &&
        r.sessionToken != null) {
      _sessionToken = r.sessionToken;
      _mustChangePassword = r.mustChangePassword;
      return true;
    }
    if (r.status == 401) {
      _userId = null;
      _sessionToken = null;
      _mustChangePassword = false;
    }
    return false;
  }

  /// 改口令（identity.md §9.1、§9.8）：成功后清除 mustChangePassword。
  /// 返回 null 表示成功；新口令本地先校验，不合规不发请求。口令不保存、不写日志。
  Future<ChangePasswordError?> changePassword(
    String loginName,
    String oldPassword,
    String newPassword,
  ) async {
    final uid = _userId;
    final token = _sessionToken;
    final t = _changePasswordTransport;
    if (uid == null || token == null || t == null) {
      return ChangePasswordError.notSignedIn;
    }
    if (!isParentPassword(newPassword, loginName)) {
      return ChangePasswordError.invalidNewPassword;
    }
    final ChangePasswordResponse r;
    try {
      r = await t(uid, oldPassword, newPassword, token);
    } catch (_) {
      return ChangePasswordError.network;
    }
    if (r.status == 200) {
      _mustChangePassword = false;
      return null;
    }
    return switch (r.error) {
      'locked' => ChangePasswordError.locked,
      'bad_request' => ChangePasswordError.invalidNewPassword,
      _ => ChangePasswordError.invalidCredentials,
    };
  }
}
