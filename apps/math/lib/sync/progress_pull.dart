// MA-47：登录后从服务端取回数学进度并与本地合并（契约 hub-contract.md §10）。
// 令牌只经 tokenOf 按次读取；取回失败一律保留本地进度，不阻塞进入学科。
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_pull.dart';

import '../progress/math_progress.dart';
import 'server_sync.dart';

/// 数学进度字段的合并规则：经验取较大值，已发放集合并集。
const Map<String, MergeKind> mathMergeRules = {
  'xp': MergeKind.maxValue,
  'awarded': MergeKind.union,
};

/// 构造数学的取回客户端；未配置有效地址时 baseUrl 为 null，不发请求。
ProgressPullClient buildMathPullClient({
  required String baseUrl,
  required String? Function() tokenOf,
  http.Client? client,
}) {
  final c = client ?? http.Client();
  return ProgressPullClient(
    subject: SubjectCode.math,
    baseUrl: parseDataPlatformBaseUrl(baseUrl),
    tokenOf: tokenOf,
    httpGet: (uri, headers) async {
      final res = await c
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 10));
      return (status: res.statusCode, body: utf8.decode(res.bodyBytes));
    },
  );
}

/// 取回结果：[merged] 为合并后的进度；[changed] 表示与本地不同（需写回）；
/// [needUpload] 表示合并结果与服务端不同（需按 §9.3 上传一次）。
class MathPullOutcome {
  const MathPullOutcome(
    this.merged, {
    this.changed = false,
    this.needUpload = false,
  });
  final MathProgress merged;
  final bool changed;
  final bool needUpload;
}

/// 取回并合并。任何失败都返回原 [local]（changed=false）。
Future<MathPullOutcome> pullAndMergeMath(
  ProgressPullClient client,
  MathProgress local,
) async {
  final res = await client.pull();
  // 没取到（未登录、断网、出错）或服务端无本科快照：保留本地，仍上传本地快照。
  if (res.status != ProgressPullStatus.ok) {
    return MathPullOutcome(local, needUpload: true);
  }
  ProgressSnapshot? snap;
  for (final s in res.snapshots) {
    if (s.unit == 'all') snap = s;
  }
  if (snap == null) return MathPullOutcome(local, needUpload: true);
  final remote = MathProgress.tryParse(jsonEncode(snap.progress));
  if (remote == null) return MathPullOutcome(local, needUpload: true);
  // 本地没有更新时间，视为最旧；xp 与 awarded 按取较大值与并集合并。
  final merged = mergeProgress(
    local: jsonDecode(local.toJson()) as Map<String, Object?>,
    remote: jsonDecode(remote.toJson()) as Map<String, Object?>,
    rules: mathMergeRules,
    remoteUpdatedAt: snap.updatedAt,
  );
  final out = MathProgress.tryParse(jsonEncode(merged));
  if (out == null) return MathPullOutcome(local, needUpload: true);
  return MathPullOutcome(
    out,
    changed: out.toJson() != local.toJson(),
    needUpload: out.toJson() != remote.toJson(),
  );
}
