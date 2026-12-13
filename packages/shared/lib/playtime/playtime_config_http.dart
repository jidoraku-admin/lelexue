/// 时长配置下发接口的客户端抓取实现（S-46-b）。
///
/// 对应身份服务 `GET /api/identity/accounts/{userId}/playtime-config`：
/// 200 返回 `{"dailyLimitMinutes":int,"reminderLeadMinutes":int}`；
/// 204 表示该账号无时长限制或后台尚未配置；其他状态码一律视为失败。
/// 本文件不含任何默认数值，也不依赖具体网络库：由各端注入 [PlaytimeHttpGet]，
/// 学科只需把 [HttpPlaytimeConfigFetcher.fetch] 交给 [CachedPlaytimeConfigSource]：
///
/// ```dart
/// final source = CachedPlaytimeConfigSource(
///     HttpPlaytimeConfigFetcher(baseUrl: base, get: myGet).fetch, store);
/// ```
library playtime_config_http;

import '../core/core.dart';

/// 平台侧的 GET 实现。网络层错误直接抛出异常。
typedef PlaytimeHttpGet = Future<PlaytimeHttpResponse> Function(
    Uri url, Map<String, String> headers);

class PlaytimeHttpResponse {
  const PlaytimeHttpResponse(this.statusCode, this.body);
  final int statusCode;
  final String body;
}

/// 下发接口返回非预期状态码。
class PlaytimeConfigFetchException implements Exception {
  const PlaytimeConfigFetchException(this.statusCode);
  final int statusCode;
  @override
  String toString() => 'PlaytimeConfigFetchException($statusCode)';
}

class HttpPlaytimeConfigFetcher {
  HttpPlaytimeConfigFetcher({
    required this.baseUrl,
    required this.get,
    this.headers = const {},
  });

  /// 身份服务（或网关）根地址，如 `https://host`，不含 `/api/identity`。
  final Uri baseUrl;
  final PlaytimeHttpGet get;

  /// 鉴权等请求头，由调用方提供（密钥不入仓库）。
  final Map<String, String> headers;

  /// 符合 [PlaytimeConfigFetcher] 签名：200 返回原始 JSON，204 返回 null，其余抛异常。
  Future<String?> fetch(UserId userId) async {
    final url = baseUrl.replace(
      pathSegments: [
        ...baseUrl.pathSegments.where((s) => s.isNotEmpty),
        'api',
        'identity',
        'accounts',
        userId.value,
        'playtime-config',
      ],
    );
    final res = await get(url, headers);
    if (res.statusCode == 200) return res.body;
    if (res.statusCode == 204) return null;
    throw PlaytimeConfigFetchException(res.statusCode);
  }
}
