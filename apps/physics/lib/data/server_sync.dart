import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_pull.dart' as pull_;

import '../core/chapter_progress.dart';

/// 数据平台地址：构建时用 `--dart-define=LELEXUE_DATA_PLATFORM_BASE_URL=服务地址` 注入；
/// 未配置为空串，不发请求（hub-contract.md 第 9.5 节）。
const String dataPlatformBaseUrlFromEnv = String.fromEnvironment(
  'LELEXUE_DATA_PLATFORM_BASE_URL',
);

const String masteryEventsPath = '/api/data-platform/mastery/events';
const String progressSyncPath = '/api/data-platform/progress/sync';

/// 物理进度上传的单元码（带学科前缀，不超过 32 个字符，hub-contract.md 第 9.3 节）。
const String physicsProgressUnit = 'physics:chapters';

/// 取当前会话令牌；未登录返回 null。学科只持有函数，不缓存令牌字符串。
typedef SessionTokenGetter = String? Function();

/// 401 后取别的标签页换发的新令牌（S-81-k AuthController.renewToken）；
/// 返回与失败令牌不同的非空令牌才重发，每次请求最多一次。
typedef RenewToken = Future<String?> Function(String? failedToken);

Future<String?> _fresh(RenewToken? renew, String failed) async {
  if (renew == null) return null;
  try {
    final t = await renew(failed);
    return (t == null || t.isEmpty || t == failed) ? null : t;
  } catch (_) {
    return null;
  }
}

/// 只接受 http/https 且带主机的绝对地址，否则返回 null。
Uri? parseDataPlatformBaseUrl(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return null;
  final u = Uri.tryParse(s);
  if (u == null || !u.hasAuthority || u.host.isEmpty) return null;
  if (u.scheme != 'http' && u.scheme != 'https') return null;
  return u;
}

String _trimUrl(Uri u) => u.toString().replaceAll(RegExp(r'/+$'), '');

/// 创建掌握事件发送函数。地址未配置或非法返回 null；
/// 无令牌时抛错（事件留在队列，不发请求）；非 2xx、网络异常、超时都抛错。
Future<void> Function(Map<String, Object?>)? createPhysicsMasterySender({
  required SessionTokenGetter? sessionToken,
  RenewToken? renewToken,
  String baseUrl = dataPlatformBaseUrlFromEnv,
  http.Client? client,
}) {
  final u = parseDataPlatformBaseUrl(baseUrl);
  if (u == null || sessionToken == null) return null;
  final base = _trimUrl(u);
  final c = client ?? http.Client();
  return (payload) async {
    final token = sessionToken();
    if (token == null) throw StateError('no session token');
    Future<http.Response> post(String t) => c
        .post(
          Uri.parse('$base$masteryEventsPath'),
          headers: {
            'content-type': 'application/json',
            'Authorization': 'Bearer $t',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 10));
    var res = await post(token);
    if (res.statusCode == 401) {
      final fresh = await _fresh(renewToken, token);
      if (fresh != null) res = await post(fresh);
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw StateError('mastery publish failed ${res.statusCode}');
    }
  };
}

/// 进度上传：本地存储为准，服务端只做备份。
/// 无令牌或未配置地址时不发请求；失败保留「待同步」，下次 [sync] 再试；
/// 401 后不重试，直到令牌值变化；400、403 不无限重试。
class PhysicsProgressSync {
  PhysicsProgressSync({
    required this.userId,
    required this.sessionToken,
    this.renewToken,
    String baseUrl = dataPlatformBaseUrlFromEnv,
    http.Client? client,
  }) : _base = parseDataPlatformBaseUrl(baseUrl),
       _client = client ?? http.Client();

  final String userId;
  final SessionTokenGetter? sessionToken;
  final RenewToken? renewToken;
  final Uri? _base;
  final http.Client _client;

  String? _pendingJson;
  String? _rejectedToken;
  bool _running = false;

  bool get hasPending => _pendingJson != null;

  /// 记录最新进度并尝试上传；返回是否已上传成功。
  Future<bool> sync(String progressJson) async {
    _pendingJson = progressJson;
    return flush();
  }

  Future<bool> flush() async {
    final base = _base;
    final getter = sessionToken;
    if (base == null || getter == null || _running) return false;
    final json = _pendingJson;
    if (json == null) return true;
    final token = getter();
    if (token == null || token == _rejectedToken) return false;
    _running = true;
    try {
      Future<http.Response> post(String t) => _client
          .post(
            Uri.parse('${_trimUrl(base)}$progressSyncPath'),
            headers: {
              'content-type': 'application/json',
              'Authorization': 'Bearer $t',
            },
            body: jsonEncode({
              'userId': userId,
              'unit': physicsProgressUnit,
              'progress': jsonDecode(json),
            }),
          )
          .timeout(const Duration(seconds: 10));
      var res = await post(token);
      if (res.statusCode == 401) {
        // S-81-k：令牌可能被别的标签页换发，取新令牌重发一次；仍 401 才当失效。
        final fresh = await _fresh(renewToken, token);
        if (fresh != null) res = await post(fresh);
      }
      if (res.statusCode >= 200 && res.statusCode < 300) {
        if (identical(_pendingJson, json)) _pendingJson = null;
        return true;
      }
      if (res.statusCode == 401) _rejectedToken = token;
      if (res.statusCode == 400 || res.statusCode == 403) {
        // 契约错误：不无限重试，丢弃本次待同步（本地数据不受影响）。
        if (identical(_pendingJson, json)) _pendingJson = null;
      }
      return false;
    } catch (_) {
      return false;
    } finally {
      _running = false;
    }
  }
}

/// 进度取回（S-53-a，hub-contract.md 第 10 节）：进入学科后取一次服务端快照，
/// 与本地逐字段合并（并集、取较大值），不清空本地。
/// 未登录、未配置地址、断网、非 2xx、401 都返回 null，由调用方保留本地进度。
class PhysicsProgressPull {
  PhysicsProgressPull({
    required SessionTokenGetter? sessionToken,
    RenewToken? renewToken,
    String baseUrl = dataPlatformBaseUrlFromEnv,
    http.Client? client,
  }) : _client = pull_.ProgressPullClient(
         subject: SubjectCode.physics,
         baseUrl: parseDataPlatformBaseUrl(baseUrl),
         tokenOf: sessionToken ?? (() => null),
         renewToken: renewToken,
         httpGet: (uri, headers) async {
           final res = await (client ?? http.Client())
               .get(uri, headers: headers)
               .timeout(const Duration(seconds: 10));
           return (status: res.statusCode, body: res.body);
         },
       );

  final pull_.ProgressPullClient _client;

  /// 取回并合并；返回合并后的进度，无可合并内容返回 null。
  Future<ChapterProgress?> pullAndMerge(ChapterProgress local) async {
    final res = await _client.pull();
    if (res.status != pull_.ProgressPullStatus.ok) return null;
    for (final s in res.snapshots) {
      if (s.unit != 'chapters') continue;
      return mergeChapterProgress(local, s.progress, s.updatedAt);
    }
    return null;
  }
}

/// 把服务端进度并入本地：slices、bosses、lessonSteps 并集，partial 同键取较大值，
/// 已通过的课内步骤对应的 partial 清除。服务端内容无法解析时返回本地。
ChapterProgress mergeChapterProgress(
  ChapterProgress local,
  Map<String, Object?> remote,
  DateTime remoteUpdatedAt,
) {
  final localMap = jsonDecode(local.toJson()) as Map<String, Object?>;
  final merged = pull_.mergeProgress(
    local: localMap,
    remote: remote,
    rules: const {
      'slices': pull_.MergeKind.union,
      'bosses': pull_.MergeKind.union,
      'lessonSteps': pull_.MergeKind.union,
      'partial': pull_.MergeKind.union,
    },
    localUpdatedAt: null,
    remoteUpdatedAt: remoteUpdatedAt,
  );
  merged['version'] = 1;
  final p = ChapterProgress.tryParse(jsonEncode(merged));
  if (p == null) return local;
  final steps = p.lessonSteps;
  return ChapterProgress(
    slices: p.slices,
    bosses: p.bosses,
    lessonSteps: steps,
    partial: {
      for (final e in p.partial.entries)
        if (!steps.contains(e.key)) e.key: e.value,
    },
  );
}
