import 'dart:convert';
import 'dart:io';

/// 包体大小检查（WBS 16.3）。
///
/// 预算依据 docs/architecture/overview.md：首次进入资源约 20MB。
/// 英语学科资源（assets/）总量上限取 14MB（EN-T-253 加入慢速音后由 12MB 调整），单个文件上限 256KB，
/// 为共通与其他资源留出余量；数值属小事，可随内容增长在此调整。
class AssetBudget {
  const AssetBudget({
    this.totalBytes = 14 * 1024 * 1024,
    this.perFileBytes = 256 * 1024,
  });

  final int totalBytes;
  final int perFileBytes;
}

class AssetBudgetReport {
  AssetBudgetReport({
    required this.totalBytes,
    required this.oversizedFiles,
    required this.unreferencedAudio,
    required this.overTotal,
  });

  final int totalBytes;

  /// 超过单文件上限的文件（相对路径）。
  final List<String> oversizedFiles;

  /// audio 目录中不在 audio_index.json 里的音频：可裁剪。
  final List<String> unreferencedAudio;

  final bool overTotal;

  bool get ok => !overTotal && oversizedFiles.isEmpty;
}

/// 检查 [assetsDir]（形如 apps/english/assets）。
AssetBudgetReport checkAssetBudget(
  Directory assetsDir, {
  AssetBudget budget = const AssetBudget(),
}) {
  var total = 0;
  final oversized = <String>[];
  final audioFiles = <String>[];
  final root = assetsDir.path;
  for (final e in assetsDir.listSync(recursive: true)) {
    if (e is! File) continue;
    final size = e.lengthSync();
    final rel = e.path.substring(root.length + 1).replaceAll('\\', '/');
    total += size;
    if (size > budget.perFileBytes) oversized.add(rel);
    if (rel.startsWith('audio/') && rel.endsWith('.wav')) {
      audioFiles.add(rel.substring('audio/'.length));
    }
  }
  final indexFile = File('$root/audio/audio_index.json');
  final referenced = indexFile.existsSync()
      ? (jsonDecode(indexFile.readAsStringSync()) as Map<String, dynamic>)
            .values
            .cast<String>()
            .toSet()
      : <String>{};
  final unreferenced =
      audioFiles
          // slow/ 下是同名正常音的慢速版（EN-T-253），按正常音的引用判断。
          .where((f) => !referenced.contains(f.replaceFirst('slow/', '')))
          .toList()
        ..sort();
  oversized.sort();
  return AssetBudgetReport(
    totalBytes: total,
    oversizedFiles: oversized,
    unreferencedAudio: unreferenced,
    overTotal: total > budget.totalBytes,
  );
}
