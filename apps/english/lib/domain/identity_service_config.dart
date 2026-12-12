import 'package:http/http.dart' as http;

import 'http_change_password_transport.dart';
import 'http_login_transport.dart';
import 'parent_login.dart';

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
