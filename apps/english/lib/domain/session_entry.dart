/// 段落编排中「新学练习」「复习」要打开哪一关（WBS 5.2，EN-T-023）。
///
/// 纯逻辑：只在已有路径上选关，不改进度、不计分。
library;

import 'progress.dart';
import 'unit.dart';

/// 新学练习：路径上第一个未通过的非复习关；它已解锁则返回，否则返回 null。
Level? nextLearnLevel(
  List<Level> path,
  Progress progress, {
  bool firstLevelLocked = false,
}) {
  for (var i = 0; i < path.length; i++) {
    final l = path[i];
    if (l.stage == Stage.review || progress.isPassed(l.id)) continue;
    if (i == 0 && firstLevelLocked) return null;
    return progress.isUnlocked(path, i) ? l : null;
  }
  return null;
}

/// 复习：路径上已解锁且有题的复习关；没有则返回 null。
Level? reviewLevel(
  List<Level> path,
  Progress progress, {
  bool firstLevelLocked = false,
}) {
  for (var i = 0; i < path.length; i++) {
    if (path[i].stage != Stage.review) continue;
    if (i == 0 && firstLevelLocked) return null;
    return progress.isUnlocked(path, i) && path[i].questions.isNotEmpty
        ? path[i]
        : null;
  }
  return null;
}
