// 第 1 单元「方块搭建」判定与关卡数据（MA-13，依据 docs/product/math-dragbuild-level-design.md）。
// 盘面：2 层 × 2 行 × 3 列 = 12 个槽位，槽位 id 为 `l{层}r{行}c{列}`（层 0 在最下）。
// 视图：正面看 = 每列取各行的最高层数；上面看 = 该行列是否有方块。
import 'package:shared/game_kit/game_kit.dart';

const int dbLayers = 2;
const int dbRows = 2;
const int dbCols = 3;

String dbSlotId(int layer, int row, int col) => 'l${layer}r${row}c$col';

final RegExp _slotPattern = RegExp(r'^l(\d)r(\d)c(\d)$');

/// 解析槽位 id 为 (层, 行, 列)；非法返回 null。
(int, int, int)? parseDbSlot(String id) {
  final m = _slotPattern.firstMatch(id);
  if (m == null) return null;
  final l = int.parse(m[1]!), r = int.parse(m[2]!), c = int.parse(m[3]!);
  if (l >= dbLayers || r >= dbRows || c >= dbCols) return null;
  return (l, r, c);
}

/// 悬空检查：上层方块下面必须有方块。
bool isSupported(Set<String> cells) {
  for (final id in cells) {
    final p = parseDbSlot(id);
    if (p == null) return false;
    if (p.$1 > 0 && !cells.contains(dbSlotId(p.$1 - 1, p.$2, p.$3))) {
      return false;
    }
  }
  return true;
}

/// 正面看：每列的最高层数（0 表示该列看不到方块）。
List<int> frontView(Set<String> cells) {
  final v = List<int>.filled(dbCols, 0);
  for (final id in cells) {
    final p = parseDbSlot(id);
    if (p == null) continue;
    if (p.$1 + 1 > v[p.$3]) v[p.$3] = p.$1 + 1;
  }
  return v;
}

/// 上面看：按行优先的 2×3 占位，'1' 有方块，'0' 没有。
String topView(Set<String> cells) {
  final b = List<bool>.filled(dbRows * dbCols, false);
  for (final id in cells) {
    final p = parseDbSlot(id);
    if (p == null) continue;
    b[p.$2 * dbCols + p.$3] = true;
  }
  return b.map((x) => x ? '1' : '0').join();
}

/// 一道方块搭建题。
class DragBuildLevel {
  const DragBuildLevel({
    required this.id,
    required this.type,
    required this.difficulty,
    required this.prompt,
    required this.front,
    this.top,
    required this.knowledgePointId,
    this.hint,
  });

  final String id;

  /// 'A' 照图搭（正面）；'B' 三视图配搭（正面 + 上面）。
  final String type;
  final int difficulty;
  final String prompt;
  final List<int> front;
  final String? top;
  final String knowledgePointId;
  final String? hint;

  /// 判定：悬空非法；空盘非法；正面（及上面）视图与目标一致才对。
  /// 不提供 perSlot（无唯一正解，只给整体对错）。
  JudgeResult judge(Placements placements) {
    final cells = placements.keys.toSet();
    if (cells.isEmpty || !isSupported(cells)) {
      return const JudgeResult(correct: false);
    }
    final f = frontView(cells);
    for (var i = 0; i < dbCols; i++) {
      if (f[i] != front[i]) return const JudgeResult(correct: false);
    }
    if (top != null && topView(cells) != top) {
      return const JudgeResult(correct: false);
    }
    return const JudgeResult(correct: true);
  }
}

/// 首批关卡：A、B 各 5 题（D 改一块依赖预置盘面，待框架支持后另行补充）。
const List<DragBuildLevel> dragBuildLevels = [
  DragBuildLevel(
    id: 'db-a1',
    type: 'A',
    difficulty: 1,
    prompt: '从正面看是这样，搭一搭吧。',
    front: [1, 1, 0],
    knowledgePointId: 'math.g3.v1.u01.k001',
    hint: '先想想从正面看，每一列有几层。',
  ),
  DragBuildLevel(
    id: 'db-a2',
    type: 'A',
    difficulty: 1,
    prompt: '从正面看是这样，搭一搭吧。',
    front: [1, 0, 1],
    knowledgePointId: 'math.g3.v1.u01.k001',
    hint: '先想想从正面看，哪一列是空的。',
  ),
  DragBuildLevel(
    id: 'db-a3',
    type: 'A',
    difficulty: 2,
    prompt: '从正面看是这样，搭一搭吧。',
    front: [2, 1, 0],
    knowledgePointId: 'math.g3.v1.u01.k002',
    hint: '先想想从正面看，最高的一列有几层。',
  ),
  DragBuildLevel(
    id: 'db-a4',
    type: 'A',
    difficulty: 2,
    prompt: '从正面看是这样，搭一搭吧。',
    front: [1, 2, 1],
    knowledgePointId: 'math.g3.v1.u01.k002',
    hint: '先想想从正面看，中间一列有几层。',
  ),
  DragBuildLevel(
    id: 'db-a5',
    type: 'A',
    difficulty: 3,
    prompt: '从正面看是这样，搭一搭吧。',
    front: [2, 2, 1],
    knowledgePointId: 'math.g3.v1.u01.k002',
    hint: '先想想从正面看，哪两列一样高。',
  ),
  DragBuildLevel(
    id: 'db-b1',
    type: 'B',
    difficulty: 1,
    prompt: '从正面和上面看都是这样，搭一搭吧。',
    front: [1, 1, 0],
    top: '110000',
    knowledgePointId: 'math.g3.v1.u01.k003',
    hint: '先想想从上面看是几行。',
  ),
  DragBuildLevel(
    id: 'db-b2',
    type: 'B',
    difficulty: 1,
    prompt: '从正面和上面看都是这样，搭一搭吧。',
    front: [1, 1, 1],
    top: '111000',
    knowledgePointId: 'math.g3.v1.u01.k003',
    hint: '先想想从上面看，方块在哪一行。',
  ),
  DragBuildLevel(
    id: 'db-b3',
    type: 'B',
    difficulty: 2,
    prompt: '从正面和上面看都是这样，搭一搭吧。',
    front: [1, 1, 1],
    top: '111100',
    knowledgePointId: 'math.g3.v1.u01.k004',
    hint: '先想想从上面看是几行。',
  ),
  DragBuildLevel(
    id: 'db-b4',
    type: 'B',
    difficulty: 2,
    prompt: '从正面和上面看都是这样，搭一搭吧。',
    front: [2, 1, 0],
    top: '110100',
    knowledgePointId: 'math.g3.v1.u01.k004',
    hint: '先想想从上面看，哪一列有两个格子。',
  ),
  DragBuildLevel(
    id: 'db-b5',
    type: 'B',
    difficulty: 3,
    prompt: '从正面和上面看都是这样，搭一搭吧。',
    front: [2, 1, 1],
    top: '111110',
    knowledgePointId: 'math.g3.v1.u01.k005',
    hint: '先想想从正面看最高的那一列在第几列。',
  ),
];
