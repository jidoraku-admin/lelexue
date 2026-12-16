// 数学接入数据平台（MA-45-a，依据 hub-contract.md §9）。
// 带会话令牌上传进度与掌握事件；本地存储仍为准，服务端只是备份。
// 学科只持有取令牌的函数，不缓存、不落盘、不打印令牌（0077）。
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared/core/core.dart';

import '../mastery/mastery_publisher.dart';

/// 构建时用 `--dart-define=LELEXUE_DATA_PLATFORM_BASE_URL=服务地址` 注入；未配置为空串，不发请求。
const String dataPlatformBaseUrlFromEnv = String.fromEnvironment(
  'LELEXUE_DATA_PLATFORM_BASE_URL',
);

const String masteryEventsPath = '/api/data-platform/mastery/events';
const String progressSyncPath = '/api/data-platform/progress/sync';

/// 契约 §9.3：数学进度的 unit 码（含 math 前缀，不超过 32 字符）。
const String mathProgressUnit = 'math:all';

/// 进度序列化上限（契约 §9.3：8 KB）。
const int progressMaxBytes = 8 * 1024;

/// 只接受 http/https 且带主机的绝对地址，否则返回 null。
Uri? parseDataPlatformBaseUrl(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return null;
  final u = Uri.tryParse(s);
  if (u == null || !u.hasAuthority || u.host.isEmpty) return null;
  if (u.scheme != 'http' && u.scheme != 'https') return null;
  return u;
}

/// 带令牌的数据平台客户端。无令牌时 [post] 抛错且不发请求。
class DataPlatformClient {
  DataPlatformClient({
    required this.baseUrl,
    required this.sessionToken,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final Uri baseUrl;
  final String? Function() sessionToken;
  final http.Client _client;

  // 401 后记下被拒的令牌；令牌变化前不再重试（契约 §9.5）。
  String? _rejected;

  Future<void> post(String path, Map<String, Object?> body) async {
    final token = sessionToken();
    if (token == null || token.isEmpty) throw StateError('no session token');
    if (token == _rejected) throw StateError('token rejected');
    final base = baseUrl.toString().replaceAll(RegExp(r'/+$'), '');
    final res = await _client
        .post(
          Uri.parse(base + path),
          headers: {
            'content-type': 'application/json',
            'authorization': 'Bearer $token',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 401) _rejected = token;
    if (res.statusCode < 200 || res.statusCode >= 300) {
      // 错误信息里不带令牌与学生信息。
      throw StateError('data platform ${res.statusCode}');
    }
  }
}

/// 创建客户端；地址未配置或非法、或没传取令牌函数时返回 null（只存本地）。
DataPlatformClient? createDataPlatformClient({
  required String? Function()? sessionToken,
  String baseUrl = dataPlatformBaseUrlFromEnv,
  http.Client? client,
}) {
  final u = parseDataPlatformBaseUrl(baseUrl);
  if (u == null || sessionToken == null) return null;
  return DataPlatformClient(
    baseUrl: u,
    sessionToken: sessionToken,
    client: client,
  );
}

/// 掌握事件发送函数；非 2xx 抛错，由发布器保留队列重试。
MasteryPublisherSender masterySenderFor(DataPlatformClient c) =>
    (payload) => c.post(masteryEventsPath, payload);

/// 进度上传：本地保存后调用 [sync]，失败保留待同步标记，下次变化或启动再试。
class ProgressSyncer {
  ProgressSyncer({required this.userId, required this.client});

  final UserId userId;
  final DataPlatformClient client;
  Map<String, Object?>? _pending;
  bool _running = false;

  bool get hasPending => _pending != null;

  /// 记下最新进度快照并尝试上传；不抛错。返回是否已上传成功。
  Future<bool> sync(Map<String, Object?> progress) async {
    if (utf8.encode(jsonEncode(progress)).length > progressMaxBytes) {
      return false; // 超限不上传，本地仍为准。
    }
    _pending = progress;
    if (_running) return false;
    _running = true;
    try {
      while (_pending != null) {
        final snap = _pending!;
        try {
          await client.post(progressSyncPath, {
            'userId': userId.value,
            'unit': mathProgressUnit,
            'progress': snap,
          });
        } catch (_) {
          return false;
        }
        if (identical(_pending, snap)) _pending = null;
      }
      return true;
    } finally {
      _running = false;
    }
  }
}
