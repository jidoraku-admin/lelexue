import 'package:http/http.dart' as http;
import 'package:shared/playtime/local_playtime_tracker.dart';
import 'package:shared/playtime/playtime_config_source.dart';

import 'prefs_playtime_store.dart';

import 'account_lifecycle.dart';
import 'guardian_consent.dart';
import 'http_account_lifecycle_transport.dart';
import 'http_change_password_transport.dart';
import 'http_guardian_consent_transport.dart';
import 'http_login_transport.dart';
import 'http_minor_state_transport.dart';
import 'minor_mode.dart';
import 'parent_login.dart';
import 'http_student_accounts_transport.dart';
import 'student_accounts.dart';
import 'student_identity.dart';

/// 共通身份服务地址（WBS 17.1，英语-87，#889）。
/// 构建时用 `--dart-define=LELEXUE_IDENTITY_BASE_URL=https://…` 注入；
/// 未配置时为空串，视为「未配置」，不发任何请求。
const String identityBaseUrlFromEnv = String.fromEnvironment(
  'LELEXUE_IDENTITY_BASE_URL',
);

/// 解析服务地址：只接受 http/https 且带主机的绝对地址，否则返回 null。
Uri? parseIdentityBaseUrl(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return null;
  final u = Uri.tryParse(s);
  if (u == null || !u.hasAuthority || u.host.isEmpty) return null;
  if (u.scheme != 'http' && u.scheme != 'https') return null;
  return u;
}

/// 用服务地址创建家长登录控制器；地址未配置或非法时返回 null。
ParentLoginController? createParentLoginController({
  String baseUrl = identityBaseUrlFromEnv,
  http.Client? client,
}) {
  final u = parseIdentityBaseUrl(baseUrl);
  if (u == null) return null;
  return ParentLoginController(
    httpLoginTransport(baseUrl: u, client: client),
    logoutTransport: httpLogoutTransport(baseUrl: u, client: client),
    refreshTransport: httpRefreshTransport(baseUrl: u, client: client),
    changePasswordTransport: httpChangePasswordTransport(
      baseUrl: u,
      client: client,
    ),
  );
}

/// 创建监护人同意提交函数（WBS 17.9，#911）；地址未配置或非法时返回 null。
/// 口令只在一次提交期间放在闭包里，提交结束即清空，不缓存。
Future<ConsentOutcome> Function(String password, bool confirmed)?
createConsentSubmit({
  required String parentId,
  required String studentId,
  required String version,
  String baseUrl = identityBaseUrlFromEnv,
  http.Client? client,
}) {
  final u = parseIdentityBaseUrl(baseUrl);
  if (u == null) return null;
  var pw = '';
  final service = GuardianConsentService(
    parent: HubStudentIdentity(parentId),
    submit: httpSubmitConsentTransport(
      baseUrl: u,
      password: () async => pw,
      client: client,
    ),
    load: httpLoadConsentTransport(baseUrl: u, client: client),
    currentVersion: version,
  );
  return (password, confirmed) async {
    pw = password;
    try {
      return await service.give(studentId: studentId, confirmed: confirmed);
    } finally {
      pw = '';
    }
  };
}

/// 创建学生登录控制器（WBS 17.2，英语-67，#893）：走 `POST /login`（type=student）。
/// [enabled] 为上线开关（2027-01-02 前为 false）；地址未配置或非法时返回 null。
StudentLoginController? createStudentLoginController({
  String baseUrl = identityBaseUrlFromEnv,
  bool enabled = false,
  http.Client? client,
}) {
  final u = parseIdentityBaseUrl(baseUrl);
  if (u == null) return null;
  return StudentLoginController(
    httpLoginTransport(baseUrl: u, type: 'student', client: client),
    enabled: enabled,
  );
}

/// 创建未成年人状态读取函数（WBS 17.7，#907）；地址未配置或非法时返回 null，
/// 调用方按未成年人处理。
MinorStateTransport? createMinorStateTransport({
  String baseUrl = identityBaseUrlFromEnv,
  http.Client? client,
  String? Function()? sessionToken,
}) {
  final u = parseIdentityBaseUrl(baseUrl);
  if (u == null) return null;
  return httpMinorStateTransport(
    baseUrl: u,
    client: client,
    sessionToken: sessionToken,
  );
}

/// 创建时长配置来源（EN-T-093，S-46-b）：走身份服务
/// `GET /api/identity/accounts/{userId}/playtime-config`，失败回退本机缓存。
/// 地址未配置或非法时返回 null（不提醒，不假设数值）。
PlaytimeConfigSource? createPlaytimeConfigSource({
  String baseUrl = identityBaseUrlFromEnv,
  http.Client? client,
  PlaytimeStore? store,
  String? Function()? sessionToken,
}) {
  final u = parseIdentityBaseUrl(baseUrl);
  if (u == null) return null;
  final c = client ?? http.Client();
  return CachedPlaytimeConfigSource(
    identityPlaytimeConfigFetcher(
      baseUrl: u,
      httpGet: (uri, headers) async {
        // 契约 9.1：无令牌不发请求（抛错，由缓存回退本机配置）。
        final token = sessionToken?.call();
        if (token == null || token.isEmpty) {
          throw StateError('no session token');
        }
        final r = await c.get(
          uri,
          headers: {...headers, 'X-Lelexue-Session-Token': token},
        );
        return (status: r.statusCode, body: r.body);
      },
    ),
    store ?? PrefsPlaytimeStore(),
  );
}

/// 创建家长侧学生账号管理服务；地址未配置或非法时返回 null。
StudentAdminService? createStudentAdminService({
  required StudentIdentity parent,
  String baseUrl = identityBaseUrlFromEnv,
  http.Client? client,
}) {
  final u = parseIdentityBaseUrl(baseUrl);
  if (u == null) return null;
  return StudentAdminService(
    parent: parent,
    create: httpCreateStudentTransport(baseUrl: u, client: client),
    reset: httpResetPasswordTransport(baseUrl: u, client: client),
  );
}

/// 创建冻结/注销服务（WBS 17.5）；地址未配置或非法时返回 null。
AccountLifecycleService? createAccountLifecycleService({
  required StudentIdentity parent,
  String baseUrl = identityBaseUrlFromEnv,
  http.Client? client,
}) {
  final u = parseIdentityBaseUrl(baseUrl);
  if (u == null) return null;
  return AccountLifecycleService(
    parentId: parent.userId,
    transport: httpLifecycleTransport(baseUrl: u, client: client),
    wipeLocal: wipeLocalEnglishData,
  );
}
