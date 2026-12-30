// 数学进度取回与合并（MA-47，契约见 hub-contract.md §10）。
// 取回由 packages/shared 的 ProgressPullClient 完成；本文件只定义数学的合并映射与结果落地。
// 令牌只经函数读取，不缓存、不记录。
import 'package:http/http.dart' as http;
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_pull.dart';

import '../progress/math_progress.dart';
import 'server_sync.dart';

/// 数学字段到合并类别：经验取较大值，已发放集合取并集。
const Map<String, MergeKind> mathMergeRules = {
  'xp': MergeKind.maxValue,
  'awarded': MergeKind.union,
  'learned': MergeKind.union,
};

/// 构造取回客户端；地址无效时 baseUrl 为 null，不发请求。
ProgressPullClient buildMathPullClient({
  required String baseUrl,
  required String? Function() sessionToken,
  Future<String?> Function(String? failed)? renewToken,
  http.Client? client,
}) {
  final c = client ?? http.Client();
  return ProgressPullClient(
    subject: SubjectCode.math,
    baseUrl: parseDataPlatformBaseUrl(baseUrl),
    tokenOf: sessionToken,
    renewToken: renewToken,
    httpGet: (uri, headers) async {
      final r = await c
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 10));
      return (status: r.statusCode, body: r.body);
    },
  );
}

/// 取回并与 [local] 合并。返回 null 表示没有可合并的服务端快照（本地保持不变）。
/// serverChanged 为 true 表示合并结果与服务端不同，应再上传一次。
Future<({MathProgress merged, bool serverChanged})?> pullMathProgress(
  ProgressPullClient client,
  MathProgress local,
) async {
  final res = await client.pull();
  if (res.status != ProgressPullStatus.ok) return null;
  ProgressSnapshot? snap;
  for (final s in res.snapshots) {
    if (s.unit == 'all') snap = s;
  }
  // 服务端还没有数学进度：把本机的传上去（serverChanged）。取回失败（上面返回 null）不上传，免得盖掉服务端的。
  if (snap == null) return (merged: local, serverChanged: true);
  final remote = _parse(snap.progress);
  if (remote == null) return null;
  final merged = mergeProgress(
    local: _toMap(local),
    remote: _toMap(remote),
    rules: mathMergeRules,
    remoteUpdatedAt: snap.updatedAt,
  );
  final m = _parse(merged);
  if (m == null) return null;
  final changed =
      m.xp != remote.xp ||
      !_sameSet(m.awarded, remote.awarded) ||
      !_sameSet(m.learned, remote.learned);
  return (merged: m, serverChanged: changed);
}

Map<String, Object?> _toMap(MathProgress p) => {
  'version': MathProgress.version,
  'xp': p.xp,
  'awarded': p.awarded.toList(),
  'learned': encodeLearned(p.learned),
};

MathProgress? _parse(Map<String, Object?> m) {
  final xp = m['xp'];
  final a = m['awarded'];
  if (xp is! int || xp < 0) return null;
  if (a is! List || a.any((e) => e is! String)) return null;
  // 旧快照没有 learned：按空处理，不当作损坏。
  final l = m['learned'];
  return MathProgress(
    xp: xp,
    awarded: a.cast<String>().toSet(),
    learned: l is List ? decodeLearned(l) : const {},
  );
}

bool _sameSet(Set<String> a, Set<String> b) =>
    a.length == b.length && a.containsAll(b);
