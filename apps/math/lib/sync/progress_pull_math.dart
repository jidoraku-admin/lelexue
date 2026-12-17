// 数学进度取回与合并（MA-47，契约见 hub-contract.md 第 10 节）。
// 只合并 `math:all` 快照里的经验与已发放集合：经验取较大值，已发放并集；本地没有的部分补上，不清空本地。
import 'package:http/http.dart' as http;
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_pull.dart';

import '../progress/math_progress.dart';
import 'server_sync.dart';

/// 数学快照字段到合并类别（经验取较大，已发放并集）。
const Map<String, MergeKind> mathMergeRules = {
  'xp': MergeKind.maxValue,
  'awarded': MergeKind.union,
};

/// 本地与服务端合并的结果。
class MathPullMerge {
  const MathPullMerge({required this.merged, required this.differsFromRemote});
  final MathProgress merged;

  /// 合并结果与服务端不同，需要再上传一次。
  final bool differsFromRemote;
}

/// 把服务端快照合并进本地进度；快照里没有数学总进度、或内容无法解析时返回 null。
MathPullMerge? mergeMathSnapshots(
  MathProgress local,
  List<ProgressSnapshot> snapshots, {
  DateTime? localUpdatedAt,
}) {
  final remote = snapshots.where((s) => s.unit == 'all').toList();
  if (remote.isEmpty) return null;
  remote.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  final snap = remote.first;
  final remoteProgress = _parseRemote(snap.progress);
  if (remoteProgress == null) return null;
  final mergedMap = mergeProgress(
    local: {'xp': local.xp, 'awarded': local.awarded.toList()},
    remote: {
      'xp': remoteProgress.xp,
      'awarded': remoteProgress.awarded.toList(),
    },
    rules: mathMergeRules,
    localUpdatedAt: localUpdatedAt,
    remoteUpdatedAt: snap.updatedAt,
  );
  final merged = MathProgress(
    xp: (mergedMap['xp'] as num).toInt(),
    awarded: (mergedMap['awarded'] as List).cast<String>().toSet(),
  );
  final same =
      merged.xp == remoteProgress.xp &&
      merged.awarded.length == remoteProgress.awarded.length &&
      merged.awarded.containsAll(remoteProgress.awarded);
  return MathPullMerge(merged: merged, differsFromRemote: !same);
}

MathProgress? _parseRemote(Map<String, Object?> m) {
  final xp = m['xp'];
  final a = m['awarded'];
  if (xp is! int || xp < 0) return null;
  if (a is! List || a.any((e) => e is! String)) return null;
  return MathProgress(xp: xp, awarded: a.cast<String>().toSet());
}

/// 用 [http.Client] 构造取回客户端；地址未配置时不发请求。
ProgressPullClient buildMathPullClient({
  required String baseUrl,
  required String? Function() sessionToken,
  http.Client? client,
}) {
  final c = client ?? http.Client();
  return ProgressPullClient(
    subject: SubjectCode.math,
    baseUrl: parseDataPlatformBaseUrl(baseUrl),
    tokenOf: sessionToken,
    httpGet: (uri, headers) async {
      final r = await c
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 10));
      return (status: r.statusCode, body: r.body);
    },
  );
}
