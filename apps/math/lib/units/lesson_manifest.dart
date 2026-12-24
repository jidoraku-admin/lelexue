// 课表（MA-43-c，依据 MA-43-a 定稿 apps/math/docs/ma-43-a-lesson-organization-design.md 第 2、7、8 节）。
// 层级：单元 → 课 → 该课掌握步骤。每个知识点恰属一课；题目按所挂知识点筛选，不改知识点编码。
// 标「待核对」的课归属须在教材 PDF 可得时复核，只改目录数据 catalog.json（MA-49-a 起课表不在代码里）。

import '../catalog/math_catalog.dart';

/// 一课。[kps] 为本单元知识点序号（如 `k001`），完整编号为 `<目录 kpPrefix>.uNN.kNNN`。
class LessonSpec {
  const LessonSpec({
    required this.unitNo,
    required this.lessonNo,
    required this.name,
    required this.kps,
    required this.kpPrefix,
    this.extension = false,
    this.mainGame,
    this.noGameReason,
    this.checkItemIds = const [],
    this.groupSize = 5,
  });

  final int unitNo;
  final int lessonNo;
  final String name;
  final List<String> kps;

  /// 综合与实践课：只作拓展入口，不卡其后一课的解锁（设计第 7 节）。
  final bool extension;

  /// 本课操作玩法（R8，目录数据 mainGame 字段）；null＝没有，保持现状。
  final String? mainGame;

  /// 没有 mainGame 时写明不做操作玩法的理由（目录数据 noGameReason 字段）。
  final String? noGameReason;

  /// 末尾「小检查」题号。
  final List<String> checkItemIds;

  /// 小检查每组题数（≤5）。
  final int groupSize;

  /// 知识点编号前缀（来自目录数据，如 `math.g3.v1`）。
  final String kpPrefix;

  /// 完整知识点编号。
  Set<String> get kpIds => {
    for (final k in kps) '$kpPrefix.u${unitNo.toString().padLeft(2, '0')}.$k',
  };
}

/// 当前册的全部课（按单元、课序），来自目录数据（MA-49-a）。
List<LessonSpec> get mathLessonManifest => MathCatalogRegistry.current.lessons;

/// 某单元的全部课（按课序）。
List<LessonSpec> lessonsOfUnit(int unitNo) => [
  for (final l in mathLessonManifest)
    if (l.unitNo == unitNo) l,
];

/// 知识点（完整编号）所属的课；不在课表中返回 null。
LessonSpec? lessonOfKnowledgePoint(String kpId) {
  for (final l in mathLessonManifest) {
    if (l.kpIds.contains(kpId)) return l;
  }
  return null;
}

/// 本课向导开场白（MA-44-a：按课给提示）；课表外返回 null（调用方回退到单元开场白）。
String? lessonGuideOpening(int unitNo, int lessonNo) =>
    MathCatalogRegistry.current.lessonOpenings['$unitNo-$lessonNo'];

/// 本课学习目标（MA-51，「学完你能……」）；目录没写则返回 null，学习页不显示。
String? lessonGoal(int unitNo, int lessonNo) =>
    MathCatalogRegistry.current.lessonGoals['$unitNo-$lessonNo'];
