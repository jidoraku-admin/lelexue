// 单元清单（MA-30，#2053）：每个单元一条记录，入口菜单、岛屿表、加载器都从这里读取。
// 第 2 单元起只需新增一条清单与一个数据文件，不改代码（0030 第 5 项）。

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

  /// 入口按钮文案。
  final String entryText;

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

  bool get hasData => dataFile != null;
}

/// 三年级上册单元清单。第 1 单元行为与此前一致；第 2 单元数据由 MA-17 导入。
/// MA-40-b：第 3～7 岛开放等级高于「前 N-2 个单元经验上限（每点 1★10+2★15+3★10）」对应等级，
/// 且不超过前 N-1 个单元上限，故第 1 单元封顶也只开第 2 岛（xpPerLevel=30）。
const List<UnitSpec> mathUnitManifest = [
  UnitSpec(
    unitNo: 1,
    title: '观察物体',
    dataFile: 'assets/data/math-g3-unit01-items.json',
    applyDataFile: 'assets/data/math-g3-unit01-apply-items.json',
    allowedGames: {'match_viewpoint', 'observe_choice', 'apply_choice'},
    guideOpening: '视视：我是视视！同一个东西，换个地方看，样子可能不一样哦。',
    entryText: '第一单元 观察物体（6 个知识点，30 题）',
    unlockLevel: 1,
    conceptKey: 'viewpoint',
  ),
  UnitSpec(
    unitNo: 2,
    title: '混合运算',
    dataFile: 'assets/data/math-g3-unit02-items.json',
    applyDataFile: 'assets/data/math-g3-unit02-apply-items.json',
    allowedGames: {'observe_choice', 'apply_choice'},
    guideOpening: '视视：先算哪一步？顺序对了，答案就对啦！',
    entryText: '第二单元 混合运算（11 个知识点，66 题）',
    unlockLevel: 2,
    conceptKeys: ['u02_order_a', 'u02_paren_b'],
    tool: ToolSpec(id: 'tool-u02-order', name: '算序笔'),
    correctText: '对啦！顺序排对了。',
  ),
  UnitSpec(
    unitNo: 3,
    title: '毫米、分米和千米',
    dataFile: 'assets/data/math-g3-unit03-items.json',
    applyDataFile: 'assets/data/math-g3-unit03-apply-items.json',
    allowedGames: {'observe_choice', 'apply_choice'},
    guideOpening: '视视：先从最小的毫米开始吧，1 厘米里藏着 10 个 1 毫米哦！',
    entryText: '第三单元 毫米、分米和千米（10 个知识点，60 题）',
    unlockLevel: 9,
    conceptKeys: ['u03_unit10_a', 'u03_kg_b'],
    tool: ToolSpec(id: 'tool-u03-ruler', name: '刻度尺'),
    correctText: '对啦！选对单位啦。',
  ),
  UnitSpec(
    unitNo: 4,
    title: '多位数乘一位数',
    dataFile: 'assets/data/math-g3-unit04-items.json',
    applyDataFile: 'assets/data/math-g3-unit04-apply-items.json',
    allowedGames: {'observe_choice', 'apply_choice'},
    guideOpening: '视视：先从最简单的开始吧，20 元的过山车，3 个人要多少钱呢？',
    entryText: '第四单元 多位数乘一位数（12 个知识点，72 题）',
    unlockLevel: 22,
    conceptKeys: ['u04_split_a', 'u04_carry_b'],
    tool: ToolSpec(id: 'tool-u04-grid', name: '竖式格'),
    correctText: '对啦！乘得对！',
  ),
  UnitSpec(
    unitNo: 5,
    title: '线和角',
    dataFile: 'assets/data/math-g3-unit05-items.json',
    applyDataFile: 'assets/data/math-g3-unit05-apply-items.json',
    allowedGames: {'observe_choice', 'apply_choice'},
    guideOpening: '视视：先来数一数，拉紧的线有几个端点吧！',
    entryText: '第五单元 线和角（9 个知识点，54 题）',
    unlockLevel: 34,
    conceptKeys: ['u05_line_a', 'u05_angle_b'],
    tool: ToolSpec(id: 'tool-u05-corner', name: '角卡'),
    correctText: '对啦！答对啦！',
  ),
  UnitSpec(
    unitNo: 6,
    title: '分数的初步认识',
    dataFile: 'assets/data/math-g3-unit06-items.json',
    applyDataFile: 'assets/data/math-g3-unit06-apply-items.json',
    allowedGames: {'observe_choice', 'apply_choice'},
    guideOpening: '视视：把一个月饼平均分成 2 份，每份是它的几分之几呢？',
    entryText: '第六单元 分数的初步认识（10 个知识点，60 题）',
    unlockLevel: 48,
    conceptKeys: ['u06_unit_fraction_a', 'u06_same_denominator_b'],
    tool: ToolSpec(id: 'tool-u06-fraction', name: '分块条'),
    correctText: '对啦！分得对！',
  ),
  UnitSpec(
    unitNo: 7,
    title: '复习与关联',
    dataFile: 'assets/data/math-g3-unit07-items.json',
    applyDataFile: 'assets/data/math-g3-unit07-apply-items.json',
    allowedGames: {'observe_choice', 'apply_choice'},
    guideOpening: '视视：先热热身吧，12 × 3 等于多少呢？',
    entryText: '第七单元 复习与关联（13 个知识点，78 题）',
    unlockLevel: 58,
    conceptKeys: ['u07_pairing_a'],
    tool: ToolSpec(id: 'tool-u07-review', name: '回看册'),
    correctText: '对啦！复习得真棒！',
  ),
];

/// 单元叫法与课本目录一致，如「第一单元」（S-45-z 真人反馈 2026-12-14）。
String mathUnitLabel(int unitNo) => unitNo >= 1 && unitNo <= 9
    ? '第${'一二三四五六七八九'[unitNo - 1]}单元'
    : '第 $unitNo 单元';

/// 按单元号取清单；不存在时返回 null。
UnitSpec? unitSpecFor(int unitNo) {
  for (final u in mathUnitManifest) {
    if (u.unitNo == unitNo) return u;
  }
  return null;
}

/// hub 作为依赖引用数学包时的资源路径（#191）。
String packageAssetPath(String dataFile) => 'packages/lelexue_math/$dataFile';
