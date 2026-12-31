/// 考试成绩与「还需再练」知识点的跨设备同步（unit-exam.md 6.1，总监 2026-12-31 决定做）。
///
/// 走现有进度通道（hub-contract.md 第 9、10 节），后台接口不改：
/// `POST /api/data-platform/progress/sync` 与 `GET /api/data-platform/progress/snapshots`。
/// 考试数据存成独立 unit：`<学科>-exam:<范围>`（范围 u01…、mid、fin、weak），
/// 与五科学习进度的取回互不干扰（取回只认 `<学科>:` 前缀）。
///
/// 只存：得分、考试时间、第几部分、各知识点 [答对数, 题数, 是否掌握]、最近一次的题号、「还需再练」知识点及来源。
/// 不存：每道题选了什么、未交卷草稿、姓名等身份信息、随机种子。
/// 测试期只用测试账号；法务复核前不对真实学生启用（docs/decisions/0099…、docs/launch-checklist.md）。
///
/// 失败处理：无令牌或没配服务地址不发请求；断网先存本机、记「待同步」，下次再补传；
/// 401 不重试直到令牌变化；400、403 丢弃待同步标记，不无限重试。令牌只从函数读取，不保存、不记录。
library exam_sync;

import 'dart:convert';

import '../core/core.dart';
import '../progress/progress_store.dart';
import 'exam_history.dart';
import 'exam_models.dart';
import 'exam_weak_points.dart';

/// 最小 HTTP 抽象：方法、地址、请求头、请求体 → 状态码与响应体；失败抛异常。
typedef ExamSyncHttp = Future<({int status, String body})> Function(
  String method,
  Uri uri,
  Map<String, String> headers,
  String? body,
);

const int examSyncMaxUnitLength = 32;
const int examSyncMaxProgressBytes = 8000; // 服务端上限 8192，留余量
const int examSyncKeepAttempts = 2;

/// 范围码：unit-u01→u01，midterm→mid，final→fin。
String examSyncScopeCode(ExamScope s) => switch (s.kind) {
      ExamKind.unit => s.unitId!,
      ExamKind.midterm => 'mid',
      ExamKind.final_ => 'fin',
    };

ExamScope? examSyncScopeOf(String code) {
  if (code == 'mid') return const ExamScope.midterm();
  if (code == 'fin') return const ExamScope.final_();
  if (!RegExp(r'^[a-z0-9._-]+$').hasMatch(code)) return null;
  return ExamScope.unit(code);
}

String examSyncUnit(SubjectCode subject, String code) => '${subject.wireName}-exam:$code';

/// 成绩编码：最近 [examSyncKeepAttempts] 次；仅最近一次带题号；超 8 KB 先去题号再去旧成绩。
Map<String, Object?> encodeExamScope({required String bookId, required List<ExamAttempt> attempts}) {
  var last = attempts.length > examSyncKeepAttempts ? attempts.sublist(attempts.length - examSyncKeepAttempts) : attempts;
  Map<String, Object?> build(bool withIds) => {
        'v': 1,
        'book': bookId,
        'attempts': [
          for (var i = 0; i < last.length; i++)
            {
              't': last[i].takenAt,
              's': last[i].score,
              if (last[i].partCount > 1) ...{'p': last[i].part, 'pc': last[i].partCount},
              'kp': last[i].kp,
              if (withIds && i == last.length - 1) 'q': last[i].questionIds,
            },
        ],
      };
  var out = build(true);
  if (utf8.encode(jsonEncode(out)).length > examSyncMaxProgressBytes) out = build(false);
  while (utf8.encode(jsonEncode(out)).length > examSyncMaxProgressBytes && last.length > 1) {
    last = last.sublist(last.length - 1);
    out = build(false);
  }
  return out;
}

/// 解码；格式不对或册不同返回 null。题号缺省为空，随机种子不上传，取回时记 0。
List<ExamAttempt>? decodeExamScope(Map<String, Object?> j, {required String bookId}) {
  try {
    if (j['book'] != bookId) return null;
    final out = <ExamAttempt>[];
    for (final a in (j['attempts'] as List)) {
      final m = a as Map;
      out.add(ExamAttempt(
        seed: 0,
        takenAt: m['t'] as String,
        score: m['s'] as int,
        part: (m['p'] as int?) ?? 0,
        partCount: (m['pc'] as int?) ?? 1,
        questionIds: m['q'] == null ? const [] : List<String>.from(m['q'] as List),
        kp: {for (final e in (m['kp'] as Map).entries) e.key as String: List<int>.from(e.value as List)},
      ));
    }
    return out;
  } on Object {
    return null;
  }
}

Map<String, Object?> encodeWeak({required String bookId, required String at, required Map<String, String> weak}) =>
    {'v': 1, 'book': bookId, 'at': at, 'w': weak};

({String at, Map<String, String> weak})? decodeWeak(Map<String, Object?> j, {required String bookId}) {
  try {
    if (j['book'] != bookId) return null;
    return (
      at: j['at'] as String,
      weak: {for (final e in (j['w'] as Map).entries) e.key as String: e.value as String},
    );
  } on Object {
    return null;
  }
}

/// 薄弱点合并：较新的一份为准（并集会把已练会的点带回来）；本机没有时间记录（从没同步过）时取并集，不丢本机练习标记。
Map<String, String> mergeWeak({
  required Map<String, String> local,
  required String? localAt,
  required Map<String, String> remote,
  required String remoteAt,
}) {
  if (localAt == null) return {...remote, ...local};
  return remoteAt.compareTo(localAt) > 0 ? Map.of(remote) : Map.of(local);
}

enum ExamSyncStatus { ok, skipped, unauthorized, failed }

class ExamSync {
  ExamSync({
    required this.storage,
    required this.subject,
    required this.userId,
    required this.bookId,
    required this.baseUrl,
    required this.http,
    required this.tokenOf,
    this.renewToken,
    this.bookScopedKeys = true,
    this.syncWeak = true,
    String Function()? nowIso,
  }) : nowIso = nowIso ?? (() => DateTime.now().toUtc().toIso8601String());

  final ProgressStorage storage;
  final SubjectCode subject;
  final UserId userId;
  final String bookId;
  final Uri? baseUrl;
  final ExamSyncHttp http;
  final String? Function() tokenOf;
  final Future<String?> Function(String? failed)? renewToken;
  final String Function() nowIso;

  /// 本机成绩键是否带册标识。数学、英语的整场流程沿用不带册的旧键，须设 false，否则读写的不是同一份。
  final bool bookScopedKeys;

  /// 是否同步「还需再练」。数学、英语的流程不记薄弱点，设 false。
  final bool syncWeak;

  String? _rejectedToken;

  late final ExamHistoryStore _history =
      ExamHistoryStore(storage: storage, subject: subject, userId: userId, bookId: bookScopedKeys ? bookId : null);
  late final WeakPointStore _weak = WeakPointStore(storage: storage, subject: subject, userId: userId, bookId: bookScopedKeys ? bookId : null);

  ProgressKey get _metaKey => ProgressKey(subject: subject, userId: userId, scope: 'examsync.$bookId');

  /// 本机同步记录：待同步的范围码、薄弱点最近一次同步/修改时间。
  Future<({Set<String> pending, String? weakAt})> _meta() async {
    final raw = await storage.read(_metaKey);
    if (raw == null) return (pending: <String>{}, weakAt: null);
    try {
      final j = jsonDecode(raw) as Map;
      return (pending: Set<String>.from(j['pending'] as List? ?? const []), weakAt: j['weakAt'] as String?);
    } on Object {
      return (pending: <String>{}, weakAt: null);
    }
  }

  Future<void> _saveMeta(Set<String> pending, String? weakAt) =>
      storage.write(_metaKey, jsonEncode({'pending': pending.toList()..sort(), if (weakAt != null) 'weakAt': weakAt}));

  /// 交卷后调用：记「待同步」并立即尝试上传，失败不抛。
  Future<ExamSyncStatus> afterSubmit(ExamScope scope) async {
    final m = await _meta();
    await _saveMeta({...m.pending, examSyncScopeCode(scope), if (syncWeak) 'weak'}, nowIso());
    return flush();
  }

  /// 练习里薄弱点变了（markPractice/clear）后可调用。
  Future<ExamSyncStatus> weakChanged() async {
    if (!syncWeak) return ExamSyncStatus.skipped;
    final m = await _meta();
    await _saveMeta({...m.pending, 'weak'}, nowIso());
    return flush();
  }

  Uri? _uri(String path) {
    final base = baseUrl;
    if (base == null) return null;
    final p = base.path.endsWith('/') ? base.path.substring(0, base.path.length - 1) : base.path;
    return base.replace(path: p + path);
  }

  Future<({int status, String body})?> _send(String method, Uri uri, String? body, String token) async {
    Future<({int status, String body})> go(String t) => http(
          method,
          uri,
          {'Authorization': 'Bearer $t', if (body != null) 'Content-Type': 'application/json'},
          body,
        );
    var res = await go(token);
    if (res.status == 401 && renewToken != null) {
      final fresh = await renewToken!(token);
      if (fresh != null && fresh.isNotEmpty && fresh != token) res = await go(fresh);
    }
    return res;
  }

  /// 补传所有「待同步」的范围。
  Future<ExamSyncStatus> flush() async {
    final uri = _uri('/api/data-platform/progress/sync');
    final token = tokenOf();
    if (uri == null || token == null || token.isEmpty) return ExamSyncStatus.skipped;
    if (_rejectedToken == token) return ExamSyncStatus.unauthorized;
    final m = await _meta();
    final left = {...m.pending};
    var status = ExamSyncStatus.ok;
    for (final code in m.pending.toList()..sort()) {
      final unit = examSyncUnit(subject, code);
      if (unit.length > examSyncMaxUnitLength) {
        left.remove(code); // 编码超长不截断，只留本机
        continue;
      }
      final Map<String, Object?>? progress;
      if (code == 'weak') {
        progress = encodeWeak(bookId: bookId, at: m.weakAt ?? nowIso(), weak: await _weak.snapshot());
      } else {
        final scope = examSyncScopeOf(code);
        final h = scope == null ? null : await _history.load(scope);
        progress = (h == null || h.attempts.isEmpty) ? null : encodeExamScope(bookId: bookId, attempts: h.attempts);
      }
      if (progress == null) {
        left.remove(code);
        continue;
      }
      try {
        final res = await _send(
          'POST',
          uri,
          jsonEncode({'userId': userId.value, 'unit': unit, 'progress': progress}),
          token,
        );
        final s = res!.status;
        if (s >= 200 && s < 300) {
          left.remove(code);
        } else if (s == 401) {
          _rejectedToken = token;
          status = ExamSyncStatus.unauthorized;
          break;
        } else if (s == 400 || s == 403) {
          left.remove(code); // 契约错误不无限重试
          status = ExamSyncStatus.failed;
        } else {
          status = ExamSyncStatus.failed;
          break;
        }
      } on Object {
        status = ExamSyncStatus.failed;
        break;
      }
    }
    await _saveMeta(left, m.weakAt);
    return status;
  }

  /// 进入考试前调用：先补传，再取回本人快照，把本册的成绩与薄弱点并入本机。不抛。
  Future<ExamSyncStatus> pull() async {
    final flushed = await flush();
    final uri = _uri('/api/data-platform/progress/snapshots');
    final token = tokenOf();
    if (uri == null || token == null || token.isEmpty) return ExamSyncStatus.skipped;
    if (_rejectedToken == token) return ExamSyncStatus.unauthorized;
    try {
      final res = await _send('GET', uri, null, token);
      final s = res!.status;
      if (s == 401) {
        _rejectedToken = token;
        return ExamSyncStatus.unauthorized;
      }
      if (s < 200 || s >= 300) return ExamSyncStatus.failed;
      final json = jsonDecode(res.body);
      if (json is! List) return ExamSyncStatus.failed;
      final prefix = '${subject.wireName}-exam:';
      var m = await _meta();
      final repush = <String>{};
      for (final item in json) {
        if (item is! Map) continue;
        final unit = item['unit'];
        final progress = item['progress'];
        final at = item['updatedAt'];
        if (unit is! String || progress is! Map || !unit.startsWith(prefix)) continue;
        final code = unit.substring(prefix.length);
        final p = Map<String, Object?>.from(progress);
        if (code == 'weak') {
          if (!syncWeak) continue;
          final d = decodeWeak(p, bookId: bookId);
          if (d == null) continue;
          final local = await _weak.snapshot();
          final merged = mergeWeak(local: local, localAt: m.weakAt, remote: d.weak, remoteAt: d.at);
          await _weak.replaceAll(merged);
          final same = merged.length == d.weak.length && merged.entries.every((e) => d.weak[e.key] == e.value);
          // 合并结果与服务端不同（本机有未同步的练习标记）：打新时间戳并回传；相同：跟随服务端时间。
          final newAt = same ? (m.weakAt != null && m.weakAt!.compareTo(d.at) > 0 ? m.weakAt : d.at) : nowIso();
          await _saveMeta(m.pending, newAt);
          if (!same) repush.add('weak');
          m = await _meta();
          continue;
        }
        final scope = examSyncScopeOf(code);
        final attempts = decodeExamScope(p, bookId: bookId);
        if (scope == null || attempts == null || at is! String) continue;
        final changed = await _history.mergeAttempts(scope, attempts);
        if (changed) {
          // 本机多出服务端没有的成绩时才回传（合并后与服务端不同）
          final h = await _history.load(scope);
          final remoteTimes = {for (final a in attempts) a.takenAt};
          final latestTwo = h.attempts.length > examSyncKeepAttempts
              ? h.attempts.sublist(h.attempts.length - examSyncKeepAttempts)
              : h.attempts;
          if (latestTwo.any((a) => !remoteTimes.contains(a.takenAt))) repush.add(code);
        }
      }
      if (repush.isNotEmpty) {
        m = await _meta();
        await _saveMeta({...m.pending, ...repush}, m.weakAt);
        await flush();
      }
      return flushed == ExamSyncStatus.ok ? ExamSyncStatus.ok : flushed;
    } on Object {
      return ExamSyncStatus.failed;
    }
  }
}

/// 总开关：构建时 `--dart-define=LELEXUE_EXAM_SYNC=true` 才启用考试成绩同步，缺省关闭。
/// 法务复核完成前，面向真实学生的构建不得打开（决定 0099）；测试站与本机测试账号可打开。
const bool examSyncEnabled = bool.fromEnvironment('LELEXUE_EXAM_SYNC');

/// 各科入口用：开关没开、没有会话令牌函数或没配服务地址时返回 null（只存本机）。
ExamSync? createExamSync({
  required ProgressStorage storage,
  required SubjectCode subject,
  required UserId userId,
  required String bookId,
  required Uri? baseUrl,
  required ExamSyncHttp http,
  required String? Function()? sessionToken,
  Future<String?> Function(String? failed)? renewToken,
  bool bookScopedKeys = true,
  bool syncWeak = true,
  bool enabled = examSyncEnabled,
}) {
  if (!enabled || sessionToken == null || baseUrl == null) return null;
  return ExamSync(
    storage: storage,
    subject: subject,
    userId: userId,
    bookId: bookId,
    baseUrl: baseUrl,
    http: http,
    tokenOf: sessionToken,
    renewToken: renewToken,
    bookScopedKeys: bookScopedKeys,
    syncWeak: syncWeak,
  );
}
