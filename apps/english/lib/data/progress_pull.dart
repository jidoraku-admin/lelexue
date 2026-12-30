import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared/core/subject_code.dart';
import 'package:shared/progress/progress_pull.dart';

import '../domain/http_analytics_transport.dart';
import '../domain/progress.dart';
import 'progress_store.dart';

/// 英语进度字段到合并类别的映射（契约 hub-contract.md 第 10.2 节，EN-T-257）。
/// 未列出的字段按「取较新」处理（补救、错题、复习排程、待发布掌握结果等）。
const Map<String, MergeKind> englishProgressMergeRules = {
  // 已完成、已解锁、已收集：并集（映射同键数值取较大值）。
  'stars': MergeKind.union,
  'mastered': MergeKind.union,
  'learned': MergeKind.union,
  'challenged': MergeKind.union,
  'attempts': MergeKind.union,
  'acceptanceAttempts': MergeKind.union,
  // 经验、次数：取较大值。
  'xp': MergeKind.maxValue,
  'bossAttempts': MergeKind.maxValue,
  'bossPassAttempts': MergeKind.maxValue,
};

/// 布尔型「已完成」字段：取「或」，不会因合并而丢失已通过的状态。
const List<String> _orBoolKeys = [
  'acceptancePassed',
  'remediationCleared',
  'remedialComeback',
];

/// 创建取回客户端（契约 10.1）。服务地址未配置或非法时 baseUrl 为 null，不发请求。
/// 令牌只经 [sessionToken] 读取，不保存、不记录。
ProgressPullClient createProgressPullClient({
  String? Function()? sessionToken,
  Future<String?> Function(String? failed)? renewToken,
  String baseUrl = dataPlatformBaseUrlFromEnv,
  http.Client? client,
}) {
  final c = client ?? http.Client();
  return ProgressPullClient(
    subject: SubjectCode.english,
    baseUrl: parseDataPlatformBaseUrl(baseUrl),
    tokenOf: sessionToken ?? () => null,
    renewToken: renewToken,
    httpGet: (uri, headers) async {
      final res = await c
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 10));
      return (status: res.statusCode, body: utf8.decode(res.bodyBytes));
    },
  );
}

/// 合并一个单元的本地与服务端进度；布尔字段取「或」。
Map<String, Object?> mergeEnglishProgress({
  required Map<String, Object?> local,
  required Map<String, Object?> remote,
  DateTime? localUpdatedAt,
  required DateTime remoteUpdatedAt,
}) {
  final merged = mergeProgress(
    local: local,
    remote: remote,
    rules: englishProgressMergeRules,
    localUpdatedAt: localUpdatedAt,
    remoteUpdatedAt: remoteUpdatedAt,
  );
  for (final k in _orBoolKeys) {
    if (local[k] == true || remote[k] == true) merged[k] = true;
  }
  return merged;
}

/// 取回服务端快照并合并到本地存储，返回本地有变化的单元代码。
/// 未登录、断网、非 2xx、401 等一律返回空列表，保留本地进度（契约 10.3）。
/// 只处理 [unitCodes] 中的单元，其余快照丢弃。
Future<List<String>> pullAndMergeProgress({
  required ProgressPullClient client,
  required Iterable<String> unitCodes,
}) async => (await pullAndMergeProgressChecked(
  client: client,
  unitCodes: unitCodes,
)).changed;

/// 同 [pullAndMergeProgress]，另外告诉调用方取回是否成功：失败时（断网、401、非 2xx）[ok] 为 false，
/// 调用方不得上传本机进度（上传是整份替换，本机比服务端少时会盖掉另一台设备的进度）。
Future<({bool ok, List<String> changed})> pullAndMergeProgressChecked({
  required ProgressPullClient client,
  required Iterable<String> unitCodes,
}) async {
  final ProgressPullResult result;
  try {
    result = await client.pull();
  } catch (_) {
    return (ok: false, changed: const <String>[]);
  }
  if (result.status != ProgressPullStatus.ok) {
    return (ok: false, changed: const <String>[]);
  }
  final known = unitCodes.toSet();
  final changed = <String>[];
  for (final snap in result.snapshots) {
    if (!known.contains(snap.unit)) continue;
    try {
      if (await _mergeOne(snap)) changed.add(snap.unit);
    } catch (_) {
      // 单个单元合并失败不影响其他单元，本地保持不变。
    }
  }
  return (ok: true, changed: changed);
}

Future<bool> _mergeOne(ProgressSnapshot snap) async {
  final store = ProgressStore(unitCode: snap.unit);
  final raw = await store.rawSnapshot();
  final Map<String, Object?> local;
  final Map<String, Object?> merged;
  if (raw == null) {
    // 只在服务端有：整体写入本地。
    local = const {};
    merged = Map<String, Object?>.from(snap.progress);
  } else {
    local = Map<String, Object?>.from((await store.load()).toJson());
    // 本地有未同步改动时，视为比服务端新；否则本地没有更新时间，视为最旧。
    merged = mergeEnglishProgress(
      local: local,
      remote: snap.progress,
      localUpdatedAt: await store.hasPendingSync()
          ? DateTime.now().toUtc()
          : null,
      remoteUpdatedAt: snap.updatedAt,
    );
  }
  final progress = Progress.fromJson(Map<String, dynamic>.from(merged));
  final normalized = progress.toJson();
  if (raw != null && _deepEquals(normalized, local)) return false;
  // 合并结果与服务端不同时才需要再上传一次。
  await store.saveMerged(
    progress,
    pendingSync: !_deepEquals(merged, snap.progress),
  );
  return true;
}

bool _deepEquals(Object? a, Object? b) {
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final k in a.keys) {
      if (!b.containsKey(k) || !_deepEquals(a[k], b[k])) return false;
    }
    return true;
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_deepEquals(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}
