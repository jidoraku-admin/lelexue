import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared/core/core.dart';

import '../scoring/chemistry_scoring.dart';

/// 数据平台地址：构建时用 `--dart-define=LELEXUE_DATA_PLATFORM_BASE_URL=服务地址` 注入；未配置不发请求。
const String dataPlatformBaseUrlFromEnv = String.fromEnvironment(
  'LELEXUE_DATA_PLATFORM_BASE_URL',
);

const String masteryEventsPath = '/api/data-platform/mastery/events';
const String progressSyncPath = '/api/data-platform/progress/sync';

/// 取当前会话令牌；未登录、已登出返回 null（hub-contract §9.1）。
typedef SessionTokenGetter = String? Function();

Uri? parseDataPlatformBaseUrl(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return null;
  final u = Uri.tryParse(s);
  if (u == null || !u.hasAuthority || u.host.isEmpty) return null;
  if (u.scheme != 'http' && u.scheme != 'https') return null;
  return u;
}

final RegExp _unitOfKp = RegExp(r'^chemistry\.(g\d+)\.(v\d+)\.(u\d+)\.k\d+$');

/// 知识点所属的服务端 unit 码：`chemistry:g9v1u02`（带学科前缀，≤32 字符，hub-contract §9.3）。
String? chemistryProgressUnit(String knowledgePointId) {
  final m = _unitOfKp.firstMatch(knowledgePointId);
  if (m == null) return null;
  final unit = 'chemistry:${m[1]}${m[2]}${m[3]}';
  return unit.length <= 32 ? unit : null;
}

/// 化学进度与掌握事件的服务端同步（C-IN-10，hub-contract §9）。
///
/// - 无令牌、无地址：不发请求，只存本地（本地存储始终为准）。
/// - 非 2xx、网络异常：保留队列，下次变化或启动时再试。
/// - 401：不重试，直到令牌变化；400、403：丢弃该条，不无限重试。
/// - 令牌只在每次请求时取用，不缓存、不写日志。
class ChemistryServerSync {
  ChemistryServerSync({
    required this.userId,
    required this.sessionToken,
    String baseUrl = dataPlatformBaseUrlFromEnv,
    http.Client? client,
  }) : _base = parseDataPlatformBaseUrl(baseUrl),
       _client = client ?? http.Client();

  final UserId userId;
  final SessionTokenGetter? sessionToken;
  final Uri? _base;
  final http.Client _client;

  final List<MasteryDraft> _queue = [];
  final Set<String> _queuedKeys = {};
  final Map<String, String> _lastSent = {}; // unit -> 已成功上传的 JSON
  String? _blockedToken; // 401 后记下的令牌，变化前不再试
  bool _running = false;
  bool _again = false;

  bool get enabled => _base != null && sessionToken != null;

  /// 待发送的掌握事件条数。
  int get pendingMastery => _queue.length;

  /// 作答后调用：取走掌握草稿入队，然后发送事件并上传进度。不抛错。
  Future<void> sync(ChemistryScoring scoring) async {
    for (final d in scoring.drainPendingMastery()) {
      if (_queuedKeys.add('${d.knowledgePointId}#${d.level}')) _queue.add(d);
    }
    if (!enabled) return;
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      do {
        _again = false;
        await _flushOnce(scoring);
      } while (_again);
    } finally {
      _running = false;
    }
  }

  Future<void> _flushOnce(ChemistryScoring scoring) async {
    final token = sessionToken?.call();
    if (token == null || token.isEmpty) return;
    if (_blockedToken != null && _blockedToken == token) return;
    _blockedToken = null;

    while (_queue.isNotEmpty) {
      final d = _queue.first;
      final r = await _post(masteryEventsPath, token, {
        'userId': userId.value,
        'subject': SubjectCode.chemistry.wireName,
        'knowledgePointId': d.knowledgePointId,
        'level': d.level,
        'achievedAt': d.achievedAt.toUtc().toIso8601String(),
      });
      if (r == _Result.retry) return;
      if (r == _Result.unauthorized) {
        _blockedToken = token;
        return;
      }
      _queue.removeAt(0); // 成功，或 400/403 契约错误：不再重发
    }

    final snaps = _progressByUnit(scoring.toJson());
    for (final e in snaps.entries) {
      final body = jsonEncode(e.value);
      if (_lastSent[e.key] == body) continue;
      final r = await _post(progressSyncPath, token, {
        'userId': userId.value,
        'unit': e.key,
        'progress': e.value,
      });
      if (r == _Result.retry) return;
      if (r == _Result.unauthorized) {
        _blockedToken = token;
        return;
      }
      _lastSent[e.key] = body;
    }
  }

  Future<_Result> _post(
    String path,
    String token,
    Map<String, Object?> payload,
  ) async {
    final base = _base.toString().replaceAll(RegExp(r'/+$'), '');
    try {
      final res = await _client
          .post(
            Uri.parse(base + path),
            headers: {
              'content-type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 10));
      final c = res.statusCode;
      if (c >= 200 && c < 300) return _Result.ok;
      if (c == 401) return _Result.unauthorized;
      if (c == 400 || c == 403) return _Result.dropped;
      return _Result.retry;
    } catch (_) {
      return _Result.retry;
    }
  }

  /// 把整份快照按单元拆开，每单元一份（单份 progress ≤ 8 KB）。
  static Map<String, Map<String, Object?>> _progressByUnit(
    Map<String, Object?> json,
  ) {
    final out = <String, Map<String, Object?>>{};
    Map<String, Object?> slot(String kp) {
      final unit = chemistryProgressUnit(kp);
      if (unit == null) return <String, Object?>{};
      return out.putIfAbsent(
        unit,
        () => <String, Object?>{
          'version': 1,
          'tallies': <Object?>[],
          'mastered': <Object?>[],
          'twoStarAt': <String, Object?>{},
          'reviewPassed': <Object?>[],
          'level2QuestionIds': <String, Object?>{},
        },
      );
    }

    for (final t in json['tallies']! as List) {
      (slot((t as Map)['kp'] as String)['tallies']! as List).add(t);
    }
    for (final t in json['mastered']! as List) {
      (slot((t as Map)['kp'] as String)['mastered']! as List).add(t);
    }
    for (final e in (json['twoStarAt']! as Map).entries) {
      (slot(e.key as String)['twoStarAt']! as Map)[e.key] = e.value;
    }
    for (final kp in json['reviewPassed']! as List) {
      (slot(kp as String)['reviewPassed']! as List).add(kp);
    }
    for (final e in (json['level2QuestionIds']! as Map).entries) {
      (slot(e.key as String)['level2QuestionIds']! as Map)[e.key] = e.value;
    }
    // 超过 8 KB 时去掉可由本地重建的题目 id 列表，不截断单元码。
    for (final p in out.values) {
      if (utf8.encode(jsonEncode(p)).length > 8 * 1024) {
        p['level2QuestionIds'] = <String, Object?>{};
      }
    }
    return out;
  }
}

enum _Result { ok, retry, unauthorized, dropped }
