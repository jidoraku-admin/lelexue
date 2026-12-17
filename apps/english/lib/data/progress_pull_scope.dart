import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/progress/progress_pull.dart';

import '../domain/http_analytics_transport.dart';
import '../domain/progress.dart';
import 'progress_store.dart';
import 'progress_sync.dart';

/// 英语进度字段的合并规则（hub-contract 10.2）；未列出的字段取较新的一份。
const Map<String, MergeKind> englishProgressMergeRules = {
  'stars': MergeKind.union,
  'mastered': MergeKind.union,
  'learned': MergeKind.union,
  'challenged': MergeKind.union,
  'attempts': MergeKind.union,
  'acceptanceAttempts': MergeKind.union,
  'xp': MergeKind.maxValue,
  'bossAttempts': MergeKind.maxValue,
  'bossPassAttempts': MergeKind.maxValue,
};

/// 一旦达成就不应丢失的布尔字段：任一侧为 true 即为 true。
const _stickyFlags = [
  'acceptancePassed',
  'remediationCleared',
  'remedialComeback',
];

/// 合并本地与服务端的单元进度 JSON（本地没有更新时间，视为最旧）。
Map<String, Object?> mergeEnglishProgress(
  Map<String, Object?> local,
  ProgressSnapshot remote,
) {
  final merged = mergeProgress(
    local: local,
    remote: remote.progress,
    rules: englishProgressMergeRules,
    remoteUpdatedAt: remote.updatedAt,
  );
  for (final f in _stickyFlags) {
    if (local[f] == true || remote.progress[f] == true) merged[f] = true;
  }
  return merged;
}

/// 创建取回客户端；服务地址或令牌来源未配置时返回 null（不发请求）。
ProgressPullClient? createProgressPullClient({
  String baseUrl = dataPlatformBaseUrlFromEnv,
  http.Client? client,
  String? Function()? sessionToken,
}) {
  final u = parseDataPlatformBaseUrl(baseUrl);
  if (u == null || sessionToken == null) return null;
  final c = client ?? http.Client();
  return ProgressPullClient(
    subject: SubjectCode.english,
    baseUrl: u,
    tokenOf: sessionToken,
    httpGet: (uri, headers) async {
      final res = await c
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 10));
      return (status: res.statusCode, body: utf8.decode(res.bodyBytes));
    },
  );
}

String _canon(Map<String, Object?> json) =>
    jsonEncode(Progress.fromJson(Map<String, dynamic>.from(json)).toJson());

/// 取回并合并服务端进度，返回本地有变化的单元数。不会抛错。
Future<int> pullAndMergeProgress(
  ProgressPullClient client, {
  ProgressUploader? uploader,
}) async {
  try {
    final res = await client.pull();
    if (res.status != ProgressPullStatus.ok) return 0;
    var changed = 0;
    final toUpload = <ProgressStore>[];
    for (final snap in res.snapshots) {
      final store = ProgressStore(unitCode: snap.unit);
      final hadLocal = await store.rawSnapshot() != null;
      final local = Map<String, Object?>.from(
        hadLocal ? (await store.load()).toJson() : <String, Object?>{},
      );
      final merged = mergeEnglishProgress(local, snap);
      final mergedJson = _canon(merged);
      if (hadLocal && mergedJson == _canon(local)) continue;
      final needUpload = mergedJson != _canon(snap.progress);
      await store.saveMerged(
        Progress.fromJson(Map<String, dynamic>.from(merged)),
        pendingUpload: needUpload,
      );
      if (needUpload) toUpload.add(store);
      changed++;
    }
    if (uploader != null && toUpload.isNotEmpty) {
      await ProgressSync(uploader: uploader).flush(toUpload);
    }
    return changed;
  } catch (_) {
    return 0; // 取回失败不影响学习，下次进入再取。
  }
}

/// 进入学科后取一次服务端进度并合并，有变化时重建子树以刷新单元地图（EN-T-257）。
/// [client] 为 null（未配置地址或无令牌来源）时什么都不做。
class ProgressPullScope extends StatefulWidget {
  const ProgressPullScope({
    super.key,
    required this.client,
    required this.child,
    this.uploader,
    this.onPulled,
  });

  final ProgressPullClient? client;
  final ProgressUploader? uploader;
  final Widget child;

  /// 测试用：取回结束后回调有变化的单元数。
  final void Function(int changed)? onPulled;

  @override
  State<ProgressPullScope> createState() => _ProgressPullScopeState();
}

class _ProgressPullScopeState extends State<ProgressPullScope> {
  int _version = 0;

  @override
  void initState() {
    super.initState();
    _pull();
  }

  Future<void> _pull() async {
    final c = widget.client;
    if (c == null) return;
    final changed = await pullAndMergeProgress(c, uploader: widget.uploader);
    widget.onPulled?.call(changed);
    if (changed > 0 && mounted) setState(() => _version++);
  }

  @override
  Widget build(BuildContext context) =>
      KeyedSubtree(key: ValueKey(_version), child: widget.child);
}
