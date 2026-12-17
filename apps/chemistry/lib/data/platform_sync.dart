import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_pull.dart';

import '../scoring/chemistry_scoring.dart';

/// 数据平台地址：构建时用 `--dart-define=LELEXUE_DATA_PLATFORM_BASE_URL=服务地址` 注入；
/// 未配置为空串，不发请求（hub-contract.md §9.5）。
const String dataPlatformBaseUrlFromEnv = String.fromEnvironment(
  'LELEXUE_DATA_PLATFORM_BASE_URL',
);

const String masteryEventsPath = '/api/data-platform/mastery/events';
const String progressSyncPath = '/api/data-platform/progress/sync';

/// 只接受 http/https 且带主机的绝对地址，否则返回 null。
Uri? parseDataPlatformBaseUrl(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return null;
  final u = Uri.tryParse(s);
  if (u == null || !u.hasAuthority || u.host.isEmpty) return null;
  if (u.scheme != 'http' && u.scheme != 'https') return null;
  return u;
}

/// 取当前会话令牌；未登录返回 null（hub-contract.md §9.1）。
typedef SessionTokenGetter = String? Function();

/// 进度分单元上传：unit 为 `chemistry:uNN`（§9.3，≤32 字符）。
String chemistryProgressUnit(int unit) =>
    'chemistry:u${unit.toString().padLeft(2, '0')}';

final RegExp _unitOfKp = RegExp(r'\.u(\d+)\.k\d+$');

int? _unitOf(String kp) {
  final m = _unitOfKp.firstMatch(kp);
  return m == null ? null : int.parse(m.group(1)!);
}

/// 把整份进度快照按单元拆开；每份仍是合法的 version 1 快照子集。
Map<int, Map<String, Object?>> splitProgressByUnit(Map<String, Object?> json) {
  final out = <int, Map<String, Object?>>{};
  Map<String, Object?> slot(int u) => out.putIfAbsent(
    u,
    () => {
      'version': 1,
      'tallies': <Object?>[],
      'mastered': <Object?>[],
      'twoStarAt': <String, Object?>{},
      'reviewPassed': <Object?>[],
      'level2QuestionIds': <String, Object?>{},
    },
  );
  for (final t in (json['tallies'] as List? ?? const [])) {
    final u = _unitOf((t as Map)['kp'] as String);
    if (u != null) (slot(u)['tallies']! as List).add(t);
  }
  for (final t in (json['mastered'] as List? ?? const [])) {
    final u = _unitOf((t as Map)['kp'] as String);
    if (u != null) (slot(u)['mastered']! as List).add(t);
  }
  for (final e in ((json['twoStarAt'] as Map?) ?? const {}).entries) {
    final u = _unitOf(e.key as String);
    if (u != null) (slot(u)['twoStarAt']! as Map)[e.key] = e.value;
  }
  for (final kp in (json['reviewPassed'] as List? ?? const [])) {
    final u = _unitOf(kp as String);
    if (u != null) (slot(u)['reviewPassed']! as List).add(kp);
  }
  for (final e in ((json['level2QuestionIds'] as Map?) ?? const {}).entries) {
    final u = _unitOf(e.key as String);
    if (u != null) (slot(u)['level2QuestionIds']! as Map)[e.key] = e.value;
  }
  return out;
}

/// 进度取回合并（C-IN-16，hub-contract.md §10.2）：把服务端各单元快照并入本地整份快照。
///
/// 规则：tallies 按 (kp, level) 取尝试次数较大的一条；mastered、reviewPassed 取并集；
/// twoStarAt 同键取较早（首次达成）；level2QuestionIds 同键取并集。只在本地有的内容原样保留。
Map<String, Object?> mergeChemistryRemote(
  Map<String, Object?> local,
  Iterable<Map<String, Object?>> remotes,
) {
  final tallies = <String, Map<Object?, Object?>>{};
  final mastered = <String, Map<Object?, Object?>>{};
  final twoStar = <String, String>{};
  final reviewed = <String>{};
  final ids = <String, Set<String>>{};
  String k(Map m) => '${m['kp']}#${m['level']}';
  void add(Map<String, Object?> j) {
    for (final t in (j['tallies'] as List? ?? const [])) {
      final m = t as Map;
      final old = tallies[k(m)];
      if (old == null || (m['attempts'] as int) > (old['attempts'] as int)) {
        tallies[k(m)] = m;
      }
    }
    for (final t in (j['mastered'] as List? ?? const [])) {
      mastered.putIfAbsent(k(t as Map), () => t);
    }
    for (final e in ((j['twoStarAt'] as Map?) ?? const {}).entries) {
      final key = e.key as String;
      final v = e.value as String;
      final old = twoStar[key];
      if (old == null || DateTime.parse(v).isBefore(DateTime.parse(old))) {
        twoStar[key] = v;
      }
    }
    reviewed.addAll(((j['reviewPassed'] as List?) ?? const []).cast<String>());
    for (final e in ((j['level2QuestionIds'] as Map?) ?? const {}).entries) {
      (ids[e.key as String] ??= {}).addAll((e.value as List).cast<String>());
    }
  }

  add(local);
  for (final r in remotes) {
    add(r);
  }
  return {
    'version': 1,
    'tallies': tallies.values.toList(),
    'mastered': mastered.values.toList(),
    'twoStarAt': twoStar,
    'reviewPassed': reviewed.toList(),
    'level2QuestionIds': {for (final e in ids.entries) e.key: e.value.toList()},
  };
}

/// 化学向数据平台上传掌握事件与进度（C-IN-10，契约见 hub-contract.md §9）。
///
/// - 无令牌或未配置地址：不发任何请求，只存本地；
/// - 非 2xx、网络异常：保留待发，下次 [flush] 再试；
/// - 401：令牌值变化前不再重试；400、403：丢弃该条，不无限重试；
/// - 令牌只在每次请求时通过 [sessionToken] 取，不缓存、不落盘、不写日志。
class ChemistryPlatformSync {
  ChemistryPlatformSync({
    required this.userId,
    required this.baseUrl,
    required this.sessionToken,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final UserId userId;
  final Uri baseUrl;
  final SessionTokenGetter sessionToken;
  final http.Client _client;

  final List<MasteryDraft> _masteryQueue = [];
  // 单元 → 待上传的最新快照（同一单元只保留最新一份）。
  final Map<int, Map<String, Object?>> _progressQueue = {};
  bool _running = false;
  bool _again = false;
  String? _rejectedToken;

  int get pendingMastery => _masteryQueue.length;
  int get pendingProgressUnits => _progressQueue.length;

  /// 进度变化后调用：入队新掌握草稿与各单元最新快照，并尝试上传。
  Future<void> onProgressChanged(ChemistryScoring scoring) {
    _masteryQueue.addAll(scoring.drainPendingMastery());
    final parts = splitProgressByUnit(scoring.toJson());
    for (final e in parts.entries) {
      _progressQueue[e.key] = e.value;
    }
    return flush();
  }

  /// 启动时把已有进度整体入队（本地为准，服务端只是备份）。
  Future<void> enqueueFullProgress(ChemistryScoring scoring) {
    for (final e in splitProgressByUnit(scoring.toJson()).entries) {
      _progressQueue[e.key] = e.value;
    }
    return flush();
  }

  /// 进度取回（C-IN-16，§10）：返回服务端的本科各单元快照；无令牌、断网、非 2xx、401 等一律返回空表，不抛出。
  Future<List<Map<String, Object?>>> pull() async {
    final client = ProgressPullClient(
      subject: SubjectCode.chemistry,
      baseUrl: baseUrl,
      tokenOf: sessionToken,
      httpGet: (uri, headers) async {
        final r = await _client
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 10));
        return (status: r.statusCode, body: r.body);
      },
    );
    final res = await client.pull();
    if (res.status != ProgressPullStatus.ok) return const [];
    return [for (final s in res.snapshots) s.progress];
  }

  /// 依次发出队列。无令牌或令牌已被拒绝（且未变化）时什么都不发。不抛错。
  Future<void> flush() async {
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      do {
        _again = false;
        await _drain();
      } while (_again);
    } finally {
      _running = false;
    }
  }

  Future<void> _drain() async {
    while (_masteryQueue.isNotEmpty) {
      final d = _masteryQueue.first;
      final r = await _post(masteryEventsPath, {
        'userId': userId.value,
        'subject': SubjectCode.chemistry.wireName,
        'knowledgePointId': d.knowledgePointId,
        'level': d.level,
        'achievedAt': d.achievedAt.toUtc().toIso8601String(),
      });
      if (r == _Result.retry) return;
      if (r == _Result.noToken) return;
      _masteryQueue.removeAt(0);
    }
    while (_progressQueue.isNotEmpty) {
      final unit = _progressQueue.keys.first;
      final snap = _progressQueue[unit]!;
      final r = await _post(progressSyncPath, {
        'userId': userId.value,
        'unit': chemistryProgressUnit(unit),
        'progress': snap,
      });
      if (r == _Result.retry || r == _Result.noToken) return;
      // 发送期间若同单元有更新快照入队，保留较新的一份。
      if (identical(_progressQueue[unit], snap)) _progressQueue.remove(unit);
    }
  }

  Future<_Result> _post(String path, Map<String, Object?> body) async {
    final token = sessionToken();
    if (token == null || token.isEmpty) return _Result.noToken;
    if (_rejectedToken == token) return _Result.noToken;
    final base = baseUrl.toString().replaceAll(RegExp(r'/+$'), '');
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
          .timeout(const Duration(seconds: 10));
      final code = res.statusCode;
      if (code >= 200 && code < 300) return _Result.ok;
      if (code == 401) {
        _rejectedToken = token;
        return _Result.noToken;
      }
      if (code == 400 || code == 403) return _Result.dropped;
      return _Result.retry;
    } catch (_) {
      return _Result.retry;
    }
  }
}

enum _Result { ok, dropped, retry, noToken }
