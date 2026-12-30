import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_pull.dart' as pull_;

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

/// 401 后取别的标签页换发的新令牌（S-81-k AuthController.renewToken）；
/// 返回与失败令牌不同的非空值才重发，null 表示真失效。
typedef RenewToken = Future<String?> Function(String? failed);

/// 进度分单元上传：unit 为 `chemistry:uNN`（§9.3，≤32 字符）。
String chemistryProgressUnit(int unit) =>
    'chemistry:u${unit.toString().padLeft(2, '0')}';

/// 「学完的课」快照在进度队列里的键（队列键本来是单元号，这里用特殊值）。
const int learnUnitKey = -1;
const String chemistryLearnUnit = 'chemistry:learn';

/// 「闯」进度（实验通关、档位、待回收错步）的快照键与服务端 unit。
const int dareUnitKey = -2;
const String chemistryDareUnit = 'chemistry:dare';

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
    this.renewToken,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final RenewToken? renewToken;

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

  /// 学习关「学完的课」单独一份快照（unit `chemistry:learn`）：{version, learned:[课]}。
  /// 并集合并，换设备取回；不和得分快照混在一起，免得影响它的合并规则。
  Future<void> enqueueLearned(Set<String> learned) {
    _progressQueue[learnUnitKey] = {
      'version': 1,
      'learned': (learned.toList()..sort()),
    };
    return flush();
  }

  /// 「闯」进度单独一份快照（unit `chemistry:dare`）。
  Future<void> enqueueDare(Map<String, Object?> snapshot) {
    _progressQueue[dareUnitKey] = snapshot;
    return flush();
  }

  /// 启动时把已有进度整体入队（本地为准，服务端只是备份）。
  Future<void> enqueueFullProgress(ChemistryScoring scoring) {
    for (final e in splitProgressByUnit(scoring.toJson()).entries) {
      _progressQueue[e.key] = e.value;
    }
    return flush();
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
        'unit': unit == learnUnitKey
            ? chemistryLearnUnit
            : unit == dareUnitKey
            ? chemistryDareUnit
            : chemistryProgressUnit(unit),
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
    try {
      var code = await _send(path, body, token);
      // 401：令牌可能被别的标签页换发；取新令牌重发一次（C-IN-262），仍 401 才算失效。
      if (code == 401 && renewToken != null) {
        final fresh = await renewToken!(token);
        if (fresh != null && fresh.isNotEmpty && fresh != token) {
          code = await _send(path, body, fresh);
        }
      }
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

  Future<int> _send(String path, Map<String, Object?> body, String token) async {
    final base = baseUrl.toString().replaceAll(RegExp(r'/+$'), '');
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
    return res.statusCode;
  }
}

enum _Result { ok, dropped, retry, noToken }

/// 进度取回（S-53-a，hub-contract.md 第 10 节）：进入学科后取一次服务端快照，
/// 与本地逐字段合并，不清空本地。
/// 未登录、未配置地址、断网、非 2xx、401 都返回 null，由调用方保留本地进度。
class ChemistryProgressPull {
  ChemistryProgressPull({
    required SessionTokenGetter? sessionToken,
    required Uri? baseUrl,
    RenewToken? renewToken,
    http.Client? client,
  }) : _client = pull_.ProgressPullClient(
         subject: SubjectCode.chemistry,
         renewToken: renewToken,
         baseUrl: baseUrl,
         tokenOf: sessionToken ?? (() => null),
         httpGet: (uri, headers) async {
           final res = await (client ?? http.Client())
               .get(uri, headers: headers)
               .timeout(const Duration(seconds: 10));
           return (status: res.statusCode, body: res.body);
         },
       );

  final pull_.ProgressPullClient _client;

  /// 最近一次取回是否成功（服务端没有化学进度也算成功）。失败时不要上传，免得盖掉服务端的。
  bool lastPullOk = false;

  /// 最近一次取回到的「闯」进度快照（没有为 null）。
  Map<String, Object?>? remoteDare;

  /// 最近一次取回到的「学完的课」（别的设备上学完的）。
  Set<String> remoteLearned = const {};

  /// 取回并合并；返回合并后的整份进度快照，无可合并内容返回 null。
  Future<Map<String, Object?>?> pullAndMerge(Map<String, Object?> local) async {
    final res = await _client.pull();
    lastPullOk = res.status == pull_.ProgressPullStatus.ok;
    remoteLearned = const {};
    remoteDare = null;
    if (!lastPullOk) return null;
    final learned = <String>{};
    final scoring = <Map<String, Object?>>[];
    for (final s in res.snapshots) {
      if (s.unit == 'learn') {
        final l = s.progress['learned'];
        if (l is List) learned.addAll(l.whereType<String>());
      } else if (s.unit == 'dare') {
        remoteDare = s.progress;
      } else {
        scoring.add(s.progress);
      }
    }
    remoteLearned = learned;
    if (scoring.isEmpty) return null;
    return mergeChemistryProgress(local, scoring);
  }
}

/// 把服务端各单元快照并入本地整份快照：
/// 作答计数取较大值，已掌握与复习通过并集，二星时间取较早，第 2 关题号并集。
/// 任一份格式不对则整体放弃合并，原样返回本地。
Map<String, Object?> mergeChemistryProgress(
  Map<String, Object?> local,
  List<Map<String, Object?>> remotes,
) {
  try {
    final tallies = <String, Map<String, Object?>>{};
    final mastered = <String, Map<String, Object?>>{};
    final twoStar = <String, String>{};
    final reviewPassed = <String>{};
    final ids = <String, Set<String>>{};
    String k(Map m) => '${m['kp']}#${m['level']}';
    void add(Map<String, Object?> j) {
      for (final t in (j['tallies'] as List? ?? const [])) {
        final m = Map<String, Object?>.from(t as Map);
        final old = tallies[k(m)];
        if (old == null) {
          tallies[k(m)] = m;
        } else {
          old['attempts'] = _maxInt(old['attempts'], m['attempts']);
          old['correct'] = _maxInt(old['correct'], m['correct']);
        }
      }
      for (final t in (j['mastered'] as List? ?? const [])) {
        final m = Map<String, Object?>.from(t as Map);
        mastered[k(m)] = m;
      }
      for (final e in ((j['twoStarAt'] as Map?) ?? const {}).entries) {
        final key = e.key as String;
        final v = e.value as String;
        final old = twoStar[key];
        if (old == null || DateTime.parse(v).isBefore(DateTime.parse(old))) {
          twoStar[key] = v;
        }
      }
      reviewPassed.addAll([
        for (final kp in (j['reviewPassed'] as List? ?? const [])) kp as String,
      ]);
      for (final e in ((j['level2QuestionIds'] as Map?) ?? const {}).entries) {
        ids.putIfAbsent(e.key as String, () => {}).addAll([
          for (final id in e.value as List) id as String,
        ]);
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
      'reviewPassed': reviewPassed.toList(),
      'level2QuestionIds': {
        for (final e in ids.entries) e.key: e.value.toList(),
      },
    };
  } catch (_) {
    return local;
  }
}

int _maxInt(Object? a, Object? b) {
  final x = a as int;
  final y = b as int;
  return x >= y ? x : y;
}
