import 'dart:convert';

import 'package:http/http.dart' as http;

import '../scoring/chemistry_scoring.dart';

/// 数据平台地址：构建时用 `--dart-define=LELEXUE_DATA_PLATFORM_BASE_URL=服务地址` 注入；未配置为空串，不发请求。
const String dataPlatformBaseUrlFromEnv = String.fromEnvironment(
  'LELEXUE_DATA_PLATFORM_BASE_URL',
);

const String masteryEventsPath = '/api/data-platform/mastery/events';
const String progressSyncPath = '/api/data-platform/progress/sync';

/// 化学进度在服务端的 unit（hub-contract.md §9.3：加学科前缀，不超过 32 字符）。
const String chemistryProgressUnit = 'chemistry:progress';

/// 只接受 http/https 且带主机的绝对地址，否则返回 null。
Uri? parseDataPlatformBaseUrl(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return null;
  final u = Uri.tryParse(s);
  if (u == null || !u.hasAuthority || u.host.isEmpty) return null;
  if (u.scheme != 'http' && u.scheme != 'https') return null;
  return u;
}

/// 化学进度与掌握事件上传（S-49-a 契约 §9，C-IN-10）。
///
/// - 无令牌（[sessionToken] 为空或返回 null）、无地址：不发请求，本地存储照常；
/// - 非 2xx、网络异常：保留待发数据，下次 [notifyChanged] 或 [flush] 再试；
/// - 401：记下失败时的令牌，令牌变化前不再重试；400、403 丢弃该次请求，不无限重试；
/// - 令牌只放在 Authorization 头，不写入本地、日志或载荷。
class ChemistryServerSync {
  ChemistryServerSync({
    required this.userId,
    required this.sessionToken,
    String baseUrl = dataPlatformBaseUrlFromEnv,
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
  }) : _base = _normalize(baseUrl),
       _client = client ?? http.Client();

  final String userId;
  final String? Function()? sessionToken;
  final Duration timeout;
  final String? _base;
  final http.Client _client;

  final List<MasteryDraft> _pendingEvents = [];
  String? _pendingProgress;
  String? _blockedToken;
  bool _running = false;

  static String? _normalize(String raw) {
    final u = parseDataPlatformBaseUrl(raw);
    return u?.toString().replaceAll(RegExp(r'/+$'), '');
  }

  /// 进度变化后调用：取出新掌握草稿与进度快照，尝试上传。
  Future<void> notifyChanged(ChemistryScoring scoring) {
    _pendingEvents.addAll(scoring.drainPendingMastery());
    _pendingProgress = jsonEncode(scoring.toJson());
    return flush();
  }

  /// 尝试发送全部待发数据；不抛错，并发调用直接返回。
  Future<void> flush() async {
    final base = _base;
    if (base == null || _running) return;
    _running = true;
    try {
      while (_pendingEvents.isNotEmpty) {
        final d = _pendingEvents.first;
        final r = await _post(base, masteryEventsPath, {
          'userId': userId,
          'subject': 'chemistry',
          'knowledgePointId': d.knowledgePointId,
          'level': d.level,
          'achievedAt': d.achievedAt.toUtc().toIso8601String(),
        });
        if (r == _Result.retry) break;
        _pendingEvents.removeAt(0);
      }
      final p = _pendingProgress;
      if (p != null) {
        final r = await _post(base, progressSyncPath, {
          'userId': userId,
          'unit': chemistryProgressUnit,
          'progress': jsonDecode(p),
        });
        if (r != _Result.retry && _pendingProgress == p) {
          _pendingProgress = null;
        }
      }
    } finally {
      _running = false;
    }
  }

  Future<_Result> _post(
    String base,
    String path,
    Map<String, Object?> body,
  ) async {
    final token = sessionToken?.call();
    if (token == null || token.isEmpty) return _Result.retry;
    if (token == _blockedToken) return _Result.retry;
    try {
      final res = await _client
          .post(
            Uri.parse('$base$path'),
            headers: {
              'content-type': 'application/json',
              'authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(timeout);
      final code = res.statusCode;
      if (code >= 200 && code < 300) return _Result.ok;
      if (code == 401) {
        _blockedToken = token;
        return _Result.retry;
      }
      if (code == 400 || code == 403) return _Result.drop;
      return _Result.retry;
    } catch (_) {
      return _Result.retry;
    }
  }
}

enum _Result { ok, drop, retry }
