// R8 选择题页降级：每课「练」的安排。纯函数，读课表里的 mainGame 开关（数据驱动，随 R1–R7 逐课打开）。
import '../units/lesson_manifest.dart';

/// 有操作玩法的课先进操作玩法、选择题放末尾「小检查」；没有的课保持现状。
class PracticePlan {
  const PracticePlan({
    required this.lessonId,
    required this.mainGame,
    required this.checkItemIds,
    required this.groupSize,
  });

  /// `<单元>-<课>`，与目录数据 key 一致。
  final String lessonId;

  /// 操作玩法标识；null＝本课没有，沿用原选择题练习。
  final String? mainGame;
  final List<String> checkItemIds;

  /// 每组小检查题数，≤5。
  final int groupSize;

  bool get hasMainGame => mainGame != null;

  /// 小检查答错只回讲解入口，不扣分。
  bool get checkPenalizes => false;

  /// 小检查的第 [group] 组（从 0 起）题号。
  List<String> checkGroup(int group) {
    final start = group * groupSize;
    if (group < 0 || start >= checkItemIds.length) return const [];
    final end = (start + groupSize).clamp(0, checkItemIds.length);
    return checkItemIds.sublist(start, end);
  }
}

/// 某课的练习安排；[manifest] 默认取当前册课表。找不到课返回无操作玩法的计划。
PracticePlan planFor(String lessonId, [List<LessonSpec>? manifest]) {
  LessonSpec? spec;
  for (final l in manifest ?? mathLessonManifest) {
    if ('${l.unitNo}-${l.lessonNo}' == lessonId) {
      spec = l;
      break;
    }
  }
  final game = spec?.mainGame;
  return PracticePlan(
    lessonId: lessonId,
    mainGame: (game == null || game.isEmpty) ? null : game,
    checkItemIds: spec?.checkItemIds ?? const [],
    groupSize: (spec?.groupSize ?? 5).clamp(1, 5),
  );
}
