import 'dart:convert';

import 'package:http/http.dart' as http;

import 'minor_mode.dart';

/// 真实读取传输层（CH-60-d，同英语 17.7）：
/// `GET /api/identity/accounts/{userId}/minor-state`。
/// 非 200 抛异常，由 [loadMinorState] 按未成年人处理。
MinorStateTransport httpMinorStateTransport({
  required Uri baseUrl,
  http.Client? client,
  Duration timeout = const Duration(seconds: 10),
  String? Function()? sessionToken,
}) {
  final c = client ?? http.Client();
  return (userId) async {
    // 无令牌不发请求（S-49-a 9.1）；调用方按未成年人处理。
    final token = sessionToken?.call();
    if (token == null || token.isEmpty) {
      throw StateError('minor-state skipped: no session token');
    }
    final base = baseUrl.toString().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse(
      '$base/api/identity/accounts/${Uri.encodeComponent(userId)}/minor-state',
    );
    final res = await c
        .get(uri, headers: {'X-Lelexue-Session-Token': token})
        .timeout(timeout);
    if (res.statusCode != 200) {
      throw StateError('minor-state failed: ${res.statusCode}');
    }
    return jsonDecode(utf8.decode(res.bodyBytes));
  };
}

/// 构建时用 dart-define 参数 LELEXUE_IDENTITY_BASE_URL 注入服务地址；未配置为空串。
const String identityBaseUrlFromEnv = String.fromEnvironment(
  'LELEXUE_IDENTITY_BASE_URL',
);

/// 只接受 http/https 且带主机的绝对地址，否则返回 null。
Uri? parseIdentityBaseUrl(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return null;
  final u = Uri.tryParse(s);
  if (u == null || !u.hasAuthority || u.host.isEmpty) return null;
  if (u.scheme != 'http' && u.scheme != 'https') return null;
  return u;
}

/// 创建读取函数；地址未配置或非法时返回 null，调用方按未成年人处理。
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
