// 方块搭建（MA-13）的题目模型、判定与适配层（#3，设计见 docs/product/math-dragbuild-design.md 第九节）。
// 3×3 网格，每格放「高度 1–3」的部件，空格为 0；视图由判定函数算出，允许多种摆法。
import 'dart:convert';

import 'package:shared/game_kit/game_kit.dart';

/// 网格边长。
const int buildGridSize = 3;

/// 一道搭建题（B1 照视图搭；B2 补全，另给总块数）。
class BuildItem {
  const BuildItem({
    required this.id,
    required this.kind,
    required this.knowledgePointId,
    required this.prompt,
    required this.top,
    this.front,
    this.total,
    this.hint,
    this.shuffleSeed = 0,
  });

  final String id;
  final String kind; // B1 | B2
  final String knowledgePointId;
  final String prompt;

  /// 从上面看：3 行字符串，X 表示有块，其余为空。
  final List<String> top;

  /// 从正面看：每列最高块数（B1）。
  final List<int>? front;

  /// 总块数（B2）。
  final int? total;
  final String? hint;
  final int shuffleSeed;

  factory BuildItem.fromJson(Map<String, dynamic> j) => BuildItem(
        id: j['id'] as String,
        kind: j['kind'] as String,
        knowledgePointId: j['knowledgePointId'] as String,
        prompt: j['prompt'] as String,
        top: (j['top'] as List).cast<String>(),
        front: (j['front'] as List?)?.cast<int>(),
        total: j['total'] as int?,
        hint: j['hint'] as String?,
        shuffleSeed: (j['shuffleSeed'] as int?) ?? 0,
      );
}

/// 解析题目 JSON：{ "items": [...] }。
List<BuildItem> parseBuildItems(String source) {
  final m = jsonDecode(source) as Map<String, dynamic>;
  return [
    for (final e in (m['items'] as List))
      BuildItem.fromJson(e as Map<String, dynamic>),
  ];
}

String buildSlotId(int row, int col) => 'r${row}c$col';

/// 部件 id（h1、h1b、h2c…）→ 高度：取第二个字符。
int buildPartHeight(String partId) => int.parse(partId[1]);

/// 由摆法算出 3×3 高度（空格 0）。
List<List<int>> buildHeights(Placements p) {
  final g = List.generate(buildGridSize, (_) => List.filled(buildGridSize, 0));
  for (var r = 0; r < buildGridSize; r++) {
    for (var c = 0; c < buildGridSize; c++) {
      final part = p[buildSlotId(r, c)];
      if (part != null) g[r][c] = buildPartHeight(part);
    }
  }
  return g;
}

/// 判定：上视图（有块的格子）必须一致；B1 再比正视图（每列最高）；B2 再比总块数。
/// 只标位置，不给正确摆法。
JudgeResult judgeBuild(BuildItem item, Placements p) {
  final h = buildHeights(p);
  final per = <String, bool>{};
  var ok = true;
  for (var r = 0; r < buildGridSize; r++) {
    for (var c = 0; c < buildGridSize; c++) {
      final want = item.top[r][c] == 'X';
      var good = (h[r][c] > 0) == want;
      final f = item.front;
      if (good && f != null && want) {
        var colMax = 0;
        for (var rr = 0; rr < buildGridSize; rr++) {
          if (h[rr][c] > colMax) colMax = h[rr][c];
        }
        if (colMax != f[c]) good = false;
      }
      per[buildSlotId(r, c)] = good;
      if (!good) ok = false;
    }
  }
  final total = item.total;
  if (ok && total != null) {
    final sum = h.expand((r) => r).fold<int>(0, (a, b) => a + b);
    if (sum != total) {
      // 总数不对：只给整体对错，不标位置。
      return const JudgeResult(correct: false);
    }
  }
  return JudgeResult(correct: ok, perSlot: per);
}

/// 把一道题映射为 DragBuildConfig（grid、部件可复用、无倒计时）。
DragBuildConfig buildConfigFor(
  BuildItem item, {
  required void Function(GameAnswer) onAnswer,
  BuildResultReporter? onResult,
}) {
  final slots = [
    for (var r = 0; r < buildGridSize; r++)
      for (var c = 0; c < buildGridSize; c++)
        DragSlot(
          id: buildSlotId(r, c),
          acceptsKind: const {'block'},
          row: r,
          col: c,
        ),
  ];
  // 部件数不得少于槽位数（§10.1）：1/2/3 块高各 3 个，均可复用。
  const suffix = ['', 'b', 'c'];
  final parts = [
    for (var h = 1; h <= 3; h++)
      for (final s in suffix)
        DragPart(
          id: 'h$h$s',
          kind: 'block',
          label: '$h 块高',
          hint: item.hint,
          reusable: true,
        ),
  ];
  return DragBuildConfig(
    onAnswer: onAnswer,
    onResult: onResult,
    id: item.id,
    slots: slots,
    parts: parts,
    layout: BuildLayout.grid,
    judge: (p) => judgeBuild(item, p),
    shuffleSeed: item.shuffleSeed,
  );
}
