// 单元清单（MA-30，#2053）：每个单元一条记录，入口菜单、岛屿表、加载器都从这里读取。
// 清单内容在目录数据里（MA-49-a），本文件只保留类型与查询函数。

import 'package:shared/story_film/story_film.dart' show StoryFilm;

import '../catalog/math_catalog.dart';

/// 单元附带的学习辅助工具（MA-24 定稿；只辅助，不给答案）。
/// 开放等级不单独存放：取所属单元的 unlockLevel。
class ToolSpec {
  const ToolSpec({required this.id, required this.name});

  /// 工具编号，如 tool-u02-order。
  final String id;

  /// 工具名称（占位文案）。
  final String name;
}

/// 一个教材单元的配置。
class UnitSpec {
  const UnitSpec({
    required this.unitNo,
    required this.title,
    required this.dataFile,
    required this.allowedGames,
    required this.guideOpening,
    required this.entryText,
    required this.unlockLevel,
    this.correctText = '对啦！你已经会从不同的地方看啦。',
    this.conceptKey,
    this.conceptKeys = const [],
    this.tool,
    this.applyDataFile,
    this.stepFiles = const {},
    this.learnFile,
    this.intro,
    this.hasChallenge = false,
    this.finishText,
    this.viewpointConcepts = false,
    this.thumbFile,
    this.storyFilm,
  });

  /// 教材单元号（也是岛屿编号）。
  final int unitNo;

  /// 单元标题，也是岛名。
  final String title;

  /// 题目数据资源路径；数据尚未入库的单元为 null（只开放入口）。
  final String? dataFile;

  /// 2★ 应用题数据资源路径（MA-34，题型 math.apply_choice）；尚未导入的单元为 null。
  final String? applyDataFile;

  /// 允许的题型（itemType 去掉 `math.` 前缀）。
  final Set<String> allowedGames;

  /// 向导开场白。
  final String guideOpening;

  /// 入口按钮文案（数据里带「（N 个知识点，M 题）」后缀；不直接给孩子看，见 [displayTitle]）。
  final String entryText;

  /// 给孩子看的单元标题：去掉「（11 个知识点，78 题）」这类量词，只留「第二单元 混合运算」。
  String get displayTitle => entryText.split('（').first.trim();

  /// 小字备注「N 个知识点」（不含题量）；数据里没有时为 null。
  String? get knowledgePointNote {
    final m = RegExp(r'（(\d+) 个知识点').firstMatch(entryText);
    return m == null ? null : '${m.group(1)} 个知识点';
  }

  /// 开岛所需等级（占位，后台可配置）。
  final int unlockLevel;

  /// 答对后的向导反馈。
  final String correctText;

  /// 概念动画键，可为空。
  final String? conceptKey;

  /// MA-32-b：第 2–7 单元概念动画键（u0X_<名>_a / _b），与 unit_concepts.dart 一一对应。
  final List<String> conceptKeys;

  /// 本单元的工具；第 1 单元为 null（总监裁定不含工具）。
  final ToolSpec? tool;

  /// 步骤类型（搭建 build、遮挡 occlusion、长度 length、角度 angle、分数 fraction）
  /// → 数据文件路径；没有该步骤的单元不写（MA-49-b，代替按单元号判断）。
  final Map<String, String> stepFiles;

  /// 学习数据路径（assets/<版本>/<册>/learn/unitNN.json）；没有则课页不显示「学」。
  final String? learnFile;

  /// 开岛动画键（目前只有 island1）；为空则不播。
  final String? intro;

  /// 本单元是否有「单元挑战」入口。
  final bool hasChallenge;

  /// 一轮做完后的结束语；为空用通用句。
  final String? finishText;

  /// 是否播放「观察物体」类概念动画（正面计数、遮挡、六个面）。
  final bool viewpointConcepts;

  /// 单元缩略图资源路径（SVG，MA-50-a，来自目录数据）；没有则用 [thumbOr] 兜底。
  final String? thumbFile;

  /// 单元故事片（MA-53，目录数据 storyFilm 项）；没有则单元页不显示「看故事」卡片。
  final StoryFilm? storyFilm;

  /// 缩略图路径；缺图时返回 [fallback]（学科主插画），不显示占位字。
  String thumbOr(String fallback) => thumbFile ?? fallback;

  bool get hasData => dataFile != null;
}

/// 当前册的单元清单，来自目录数据（MA-49-a，assets/<版本>/<册>/catalog.json）。
/// 入口须先 loadMathCatalog；新增单元只改数据，不改代码。
List<UnitSpec> get mathUnitManifest => MathCatalogRegistry.current.units;

/// 单元叫法与课本目录一致，如「第一单元」（S-45-z 真人反馈 2026-12-14）。
String mathUnitLabel(int unitNo) {
  const d = '零一二三四五六七八九';
  if (unitNo < 1 || unitNo > 99) return '第 $unitNo 单元';
  if (unitNo < 10) return '第${d[unitNo]}单元';
  // 通用中文数字（A2）：不再限制单元数。
  final tens = unitNo ~/ 10;
  final ones = unitNo % 10;
  final head = tens == 1 ? '' : d[tens];
  final tail = ones == 0 ? '' : d[ones];
  return '第$head十$tail单元';
}

/// 按单元号取清单；不存在时返回 null。
UnitSpec? unitSpecFor(int unitNo) {
  for (final u in mathUnitManifest) {
    if (u.unitNo == unitNo) return u;
  }
  return null;
}

/// hub 作为依赖引用数学包时的资源路径（#191）。
String packageAssetPath(String dataFile) => 'packages/lelexue_math/$dataFile';
