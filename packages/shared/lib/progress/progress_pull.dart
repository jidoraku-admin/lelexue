/// 进度取回客户端与通用合并工具（S-53-a）。依据 docs/architecture/shared/hub-contract.md 第 10 节。
///
/// 共通不绑定网络库：由学科注入 [ProgressPullHttpGet]。令牌只通过 tokenOf 函数读取，
/// 不保存、不记录（0077 数据最小化）。
library progress_pull;

import 'dart:convert';

import '../core/core.dart';

/// 合并规则类别。
enum MergeKind {
  /// 已完成、已解锁、已收集：并集。
  union,

  /// 星数、最高分、经验、连续天数：取较大值。
  maxValue,

  /// 其余：取较新的一份。
  newer,
}

/// 一条服务端快照。
class ProgressSnapshot {
  const ProgressSnapshot({
    required this.unit,
    required this.progress,
    required this.updatedAt,
  });

  /// 本科单元码（已去掉学科前缀）。
  final String unit;
  final Map<String, Object?> progress;
  final DateTime updatedAt;
}

/// 从服务端 unit 取本科单元码；不属于本科返回 null。
String? unitOfSubject(SubjectCode subject, String serverUnit) {
  if (subject == SubjectCode.english) {
    return serverUnit.contains(':') || serverUnit.isEmpty ? null : serverUnit;
  }
  final prefix = subject.wireName + ':';
  if (!serverUnit.startsWith(prefix) || serverUnit.length == prefix.length)
    return null;
  return serverUnit.substring(prefix.length);
}

/// 解析 GET snapshots 的响应体，只保留本科快照；格式错误的条目跳过，整体非数组返回 null。
List<ProgressSnapshot>? parseSnapshots(SubjectCode subject, String body) {
  final Object? json;
  try {
    json = jsonDecode(body);
  } on FormatException {
    return null;
  }
  if (json is! List) return null;
  final out = <ProgressSnapshot>[];
  for (final item in json) {
    if (item is! Map) continue;
    final unit = item['unit'];
    final progress = item['progress'];
    final at = item['updatedAt'];
    if (unit is! String || progress is! Map || at is! String) continue;
    final code = unitOfSubject(subject, unit);
    final time = DateTime.tryParse(at);
    if (code == null || time == null) continue;
    out.add(
      ProgressSnapshot(
        unit: code,
        progress: Map<String, Object?>.from(progress),
        updatedAt: time.toUtc(),
      ),
    );
  }
  return out;
}

/// 合并两份进度。[rules] 是本科字段名到类别的映射，未列出的字段按 [MergeKind.newer]。
/// [localUpdatedAt] 为 null 视为最旧；[remoteUpdatedAt] 晚于本地时取服务端的值。
/// 不丢本地字段：只在一侧存在的字段原样保留。
Map<String, Object?> mergeProgress({
  required Map<String, Object?> local,
  required Map<String, Object?> remote,
  required Map<String, MergeKind> rules,
  DateTime? localUpdatedAt,
  required DateTime remoteUpdatedAt,
}) {
  final remoteNewer =
      localUpdatedAt == null || remoteUpdatedAt.isAfter(localUpdatedAt);
  final out = <String, Object?>{};
  for (final key in {...local.keys, ...remote.keys}) {
    final hasL = local.containsKey(key);
    final hasR = remote.containsKey(key);
    if (!hasR) {
      out[key] = local[key];
    } else if (!hasL) {
      out[key] = remote[key];
    } else {
      switch (rules[key] ?? MergeKind.newer) {
        case MergeKind.union:
          out[key] = _union(local[key], remote[key], remoteNewer);
        case MergeKind.maxValue:
          out[key] = _max(local[key], remote[key], remoteNewer);
        case MergeKind.newer:
          out[key] = remoteNewer ? remote[key] : local[key];
      }
    }
  }
  return out;
}

Object? _union(Object? l, Object? r, bool remoteNewer) {
  if (l is List && r is List) {
    final seen = <String>{};
    final out = <Object?>[];
    for (final v in [...l, ...r]) {
      if (seen.add(jsonEncode(v))) out.add(v);
    }
    return out;
  }
  if (l is Map && r is Map) {
    final out = <String, Object?>{};
    for (final k in {...l.keys, ...r.keys}.cast<String>()) {
      if (!l.containsKey(k)) {
        out[k] = r[k];
      } else if (!r.containsKey(k)) {
        out[k] = l[k];
      } else {
        final a = l[k];
        final b = r[k];
        if (a is bool && b is bool) {
          out[k] = a || b;
        } else if (a is num && b is num) {
          out[k] = a >= b ? a : b;
        } else {
          out[k] = remoteNewer ? b : a;
        }
      }
    }
    return out;
  }
  return remoteNewer ? r : l;
}

Object? _max(Object? l, Object? r, bool remoteNewer) {
  if (l is num && r is num) return l >= r ? l : r;
  return remoteNewer ? r : l;
}

/// 最小 HTTP GET 抽象，返回状态码与响应体；失败抛异常。
typedef ProgressPullHttpGet = Future<({int status, String body})> Function(
  Uri uri,
  Map<String, String> headers,
);

/// 取回结果状态。
enum ProgressPullStatus {
  /// 已取回（snapshots 可能为空）。
  ok,

  /// 未登录或未配置服务地址，没有发请求。
  skipped,

  /// 401，令牌未变化前不再重试。
  unauthorized,

  /// 断网、非 2xx 或解析失败，下次进入再取。
  failed,
}

class ProgressPullResult {
  const ProgressPullResult(this.status, [this.snapshots = const []]);
  final ProgressPullStatus status;
  final List<ProgressSnapshot> snapshots;
}

/// 进度取回客户端。每个学科入口持有一个实例。
class ProgressPullClient {
  ProgressPullClient({
    required this.subject,
    required this.baseUrl,
    required this.httpGet,
    required this.tokenOf,
    this.renewToken,
  });

  /// 401 后取别的标签页换发的新令牌（S-81-k）；返回与 failed 不同的令牌才重发，
  /// 每次取回最多重发一次，返回 null 或同一令牌则按真失效处理。
  final Future<String?> Function(String? failed)? renewToken;

  final SubjectCode subject;

  /// 服务地址（来自 LELEXUE_DATA_PLATFORM_BASE_URL）；为 null 不发请求。
  final Uri? baseUrl;
  final ProgressPullHttpGet httpGet;
  final String? Function() tokenOf;

  String? _rejectedToken;

  Future<ProgressPullResult> pull() async {
    final base = baseUrl;
    final token = tokenOf();
    if (base == null || token == null || token.isEmpty) {
      return const ProgressPullResult(ProgressPullStatus.skipped);
    }
    if (_rejectedToken == token) {
      return const ProgressPullResult(ProgressPullStatus.unauthorized);
    }
    final basePath = base.path.endsWith('/')
        ? base.path.substring(0, base.path.length - 1)
        : base.path;
    final uri = base.replace(
      path: basePath + '/api/data-platform/progress/snapshots',
    );
    try {
      var res = await httpGet(uri, {'Authorization': 'Bearer ' + token});
      if (res.status == 401 && renewToken != null) {
        final fresh = await renewToken!(token);
        if (fresh != null && fresh.isNotEmpty && fresh != token) {
          res = await httpGet(uri, {'Authorization': 'Bearer ' + fresh});
        }
      }
      if (res.status == 401) {
        _rejectedToken = token;
        return const ProgressPullResult(ProgressPullStatus.unauthorized);
      }
      if (res.status < 200 || res.status >= 300) {
        return const ProgressPullResult(ProgressPullStatus.failed);
      }
      final snaps = parseSnapshots(subject, res.body);
      if (snaps == null)
        return const ProgressPullResult(ProgressPullStatus.failed);
      return ProgressPullResult(ProgressPullStatus.ok, snaps);
    } catch (_) {
      return const ProgressPullResult(ProgressPullStatus.failed);
    }
  }
}
