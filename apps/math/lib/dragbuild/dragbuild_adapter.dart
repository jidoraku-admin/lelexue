// 方块搭建适配层：把 DragBuildLevel 映射为共通 DragBuildConfig（game-kit.md §10.5）。
import 'package:shared/game_kit/game_kit.dart';

import 'dragbuild_judge.dart';

/// 星级（设计稿第三节）：1 次通过 3 颗，2–3 次 2 颗，其余 1 颗。
int dragBuildStars(int attempt) {
  if (attempt <= 1) return 3;
  if (attempt <= 3) return 2;
  return 1;
}

/// 生成配置：layout = grid，部件 reusable，判定用数学自己的 judge；不倒计时。
DragBuildConfig buildDragBuildConfig(
  DragBuildLevel level, {
  required AnswerReporter onAnswer,
  BuildResultReporter? onResult,
  int shuffleSeed = 1,
}) {
  return DragBuildConfig(
    onAnswer: onAnswer,
    onResult: onResult,
    id: level.id,
    layout: BuildLayout.grid,
    slots: [
      for (var l = 0; l < dbLayers; l++)
        for (var r = 0; r < dbRows; r++)
          for (var c = 0; c < dbCols; c++)
            DragSlot(
              id: dbSlotId(l, r, c),
              acceptsKind: const {'cube'},
              row: r,
              col: c,
            ),
    ],
    // 框架要求部件数不少于槽位数（§10.1），故给 12 个同类可重复使用的方块。
    parts: [
      for (var i = 0; i < dbLayers * dbRows * dbCols; i++)
        DragPart(
          id: 'cube$i',
          kind: 'cube',
          label: '方块',
          hint: level.hint,
          reusable: true,
        ),
    ],
    judge: level.judge,
    shuffleSeed: shuffleSeed,
  );
}
