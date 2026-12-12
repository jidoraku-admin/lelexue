// 数学「方块搭建」适配层（MA-13，#3）：纯函数视图计算、判定与 DragBuildConfig 映射。
// 依据 docs/product/math-dragbuild-level-design.md 与 game-kit.md §10。
// 模型：3×3 底面格（行 row 由前到后、列 col 由左到右），每格放一摞 0–3 块
// （部件 h1/h2/h3，可复用；空格即 0；一摞即连续叠放，不存在悬空）。
import 'package:shared/game_kit/game_kit.dart';

const int kGrid = 3;
const int kMaxStack = 3;

String slotId(int row, int col) => 'r${row}c$col';

/// 摆法 → 每格高度（行优先，长度 9）。
List<int> heightsOf(Placements p) => [
  for (var r = 0; r < kGrid; r++)
    for (var c = 0; c < kGrid; c++) _h(p[slotId(r, c)]),
];

int _h(String? partId) {
  if (partId == null) return 0;
  return int.tryParse(partId.substring(1, 2)) ?? 0; // h1、h2_1 等，取第二位
}

int blockCount(List<int> h) => h.fold(0, (a, b) => a + b);

/// 摆法是否合法：9 格，每格 0–3。
bool isValid(List<int> h) =>
    h.length == kGrid * kGrid && h.every((x) => x >= 0 && x <= kMaxStack);

int _max(int a, int b) => a > b ? a : b;

/// 从正面看：每列的最大高度（左到右）。
List<int> frontView(List<int> h) => [
  for (var c = 0; c < kGrid; c++)
    [for (var r = 0; r < kGrid; r++) h[r * kGrid + c]].reduce(_max),
];

/// 从左面看：每行的最大高度（前到后）。
List<int> leftView(List<int> h) => [
  for (var r = 0; r < kGrid; r++)
    [for (var c = 0; c < kGrid; c++) h[r * kGrid + c]].reduce(_max),
];

/// 从上面看：每格是否有块（行优先）。
List<bool> topView(List<int> h) => [for (final x in h) x > 0];

enum BuildKind { a, b, d }

/// 一道搭建题。a：只给正面；b：正面 + 上面（或左面）；d：已搭好，只改一格。
class BuildPuzzle {
  const BuildPuzzle({
    required this.id,
    required this.kind,
    required this.level,
    required this.knowledgePointId,
    required this.prompt,
    required this.front,
    this.top,
    this.left,
    this.initial,
    this.hint,
  });

  final String id;
  final BuildKind kind;
  final int level; // 1–3，块数上限 4/6/9
  final String knowledgePointId;
  final String prompt;
  final List<int> front;
  final List<bool>? top;
  final List<int>? left;

  /// 仅 d 类：初始摆法（每格高度），玩家只能改一格。
  final List<int>? initial;
  final String? hint;

  int get maxBlocks => const [4, 6, 9][level - 1];
}

bool _eq<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// 判定：视图一致 + 块数不超过上限（无唯一正解，只给整体对错）。
/// d 类还要求与初始摆法恰好有一格不同。
bool judgePuzzle(BuildPuzzle p, List<int> h) {
  if (!isValid(h) || blockCount(h) == 0 || blockCount(h) > p.maxBlocks) {
    return false;
  }
  if (!_eq(frontView(h), p.front)) return false;
  if (p.top != null && !_eq(topView(h), p.top!)) return false;
  if (p.left != null && !_eq(leftView(h), p.left!)) return false;
  if (p.kind == BuildKind.d) {
    final init = p.initial!;
    var diff = 0;
    for (var i = 0; i < h.length; i++) {
      if (h[i] != init[i]) diff++;
    }
    if (diff != 1) return false;
  }
  return true;
}

/// 星级（设计稿 §三）：1 次通过 3 颗，2–3 次 2 颗，其余 1 颗。
int starsForAttempt(int attempt) => attempt <= 1 ? 3 : (attempt <= 3 ? 2 : 1);

/// 映射为共通框架配置（layout = grid，部件可复用，judge 由数学提供）。
DragBuildConfig buildConfigFor(
  BuildPuzzle p, {
  required AnswerReporter onAnswer,
  BuildResultReporter? onResult,
  int shuffleSeed = 0,
}) {
  return DragBuildConfig(
    onAnswer: onAnswer,
    onResult: onResult,
    id: p.id,
    layout: BuildLayout.grid,
    slots: [
      for (var r = 0; r < kGrid; r++)
        for (var c = 0; c < kGrid; c++)
          DragSlot(
            id: slotId(r, c),
            acceptsKind: const {'stack'},
            row: r,
            col: c,
          ),
    ],
    parts: [
      // 框架要求部件数不少于槽位数（9），每种高度各备 3 个托盘部件，均可复用。
      for (var i = 0; i < kGrid; i++)
        for (var n = 1; n <= kMaxStack; n++)
          DragPart(
            id: i == 0 ? 'h$n' : 'h${n}_$i',
            kind: 'stack',
            label: '$n 块',
            reusable: true,
            hint: p.hint,
          ),
    ],
    judge: (placements) =>
        JudgeResult(correct: judgePuzzle(p, heightsOf(placements))),
    shuffleSeed: shuffleSeed,
  );
}
