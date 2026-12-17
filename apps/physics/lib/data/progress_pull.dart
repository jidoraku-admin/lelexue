import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_pull.dart';

import '../core/chapter_progress.dart';
import 'server_sync.dart';

/// 物理进度取回（PH-IN-19，依据 hub-contract.md 第 10 节）。
/// 服务端单元码去掉学科前缀后为 `chapters`（与上传的 `physics:chapters` 对应）。
const String physicsPulledUnit = 'chapters';

/// 本科字段合并映射：已通过的关卡与 Boss 取并集；其余取较新的一份。
const Map<String, MergeKind> physicsMergeRules = {
  'slices': MergeKind.union,
  'bosses': MergeKind.union,
  'lessonSteps': MergeKind.union,
  'partial': MergeKind.union,
};

/// 把服务端快照合并进本地进度。不清空本地；没有本科快照或快照无法解析时返回 [local]。
/// 已通过的课内步骤不再保留中途进度。
ChapterProgress mergeRemoteChapterProgress(
  ChapterProgress local,
  List<ProgressSnapshot> snapshots,
) {
  ProgressSnapshot? snap;
  for (final s in snapshots) {
    if (s.unit == physicsPulledUnit) snap = s;
  }
  if (snap == null) return local;
  final remote = ChapterProgress.tryParse(jsonEncode(snap.progress));
  if (remote == null) return local;
  final merged = mergeProgress(
    local: jsonDecode(local.toJson()) as Map<String, Object?>,
    remote: jsonDecode(remote.toJson()) as Map<String, Object?>,
    rules: physicsMergeRules,
    remoteUpdatedAt: snap.updatedAt,
  );
  final parsed = ChapterProgress.tryParse(jsonEncode(merged));
  if (parsed == null) return local;
  final done = parsed.lessonSteps;
  return ChapterProgress(
    slices: parsed.slices,
    bosses: parsed.bosses,
    lessonSteps: parsed.lessonSteps,
    partial: {
      for (final e in parsed.partial.entries)
        if (!done.contains(e.key)) e.key: e.value,
    },
  );
}

/// 创建取回客户端。令牌只通过函数读取；地址未配置不发请求。
ProgressPullClient createPhysicsProgressPull({
  required SessionTokenGetter? sessionToken,
  String baseUrl = dataPlatformBaseUrlFromEnv,
  http.Client? client,
}) {
  final c = client ?? http.Client();
  return ProgressPullClient(
    subject: SubjectCode.physics,
    baseUrl: parseDataPlatformBaseUrl(baseUrl),
    tokenOf: sessionToken ?? () => null,
    httpGet: (uri, headers) async {
      final res = await c.get(uri, headers: headers).timeout(
        const Duration(seconds: 10),
      );
      return (status: res.statusCode, body: res.body);
    },
  );
}
