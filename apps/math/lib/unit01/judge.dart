// 第 1 单元「观察物体」的判题（学科适配层，#3）。
// 不依赖共通 game kit（0010 第 6 条：框架验证前其他学科不采用），不计分。
import 'package:shared/question/choice_shuffle.dart';

export '../catalog/kp_id.dart'
    show isValidKnowledgePointId, knowledgePointIdPattern;

/// 一道题（与 docs/data/math-g3-unit01-items.json 的字段对应）。
class Unit01Item {
  const Unit01Item({
    required this.id,
    required this.game,
    required this.prompt,
    required this.answer,
    required this.distractors,
    this.hint,
    this.explanation,
    this.imageAsset,
    this.blanks,
    this.sourceId,
    this.seq,
  });

  /// 知识点 id（掌握度、概念动画、课内筛选按它聚合）。同一知识点的多道题 id 相同；
  /// 按「题」记的地方（补做去重、错题本、错题回收、「本次答对」）一律用 [itemId]（MA-203）。
  final String id;
  final String game;
  final String prompt;
  final String answer;
  final List<String> distractors;

  /// 答错后的观察角度提示（向导「视视」定稿文案，可为空）。
  final String? hint;

  /// 这道题的解析（数据里 explanation.text，答错后展示，MA-205）；没有时为空。
  final String? explanation;

  /// 题干配图资源路径（可选，第 5、6 单元用）。
  final String? imageAsset;

  /// 填空题（math.apply_fill，MA-94）的标准答案，每个空一项；选择题为 null。
  /// 此时 [answer] 是各空用「、」连起来的展示文字，[distractors] 为空。
  final List<String>? blanks;

  /// 数据文件里这道题自己的 id（如 `math.g3.v1.u02.i017`）；[id] 是知识点 id，同点多题重复。
  /// MA-136：显示位置按它均衡分布。
  final String? sourceId;

  /// 这道题在数据文件里的先后序号（从 0 起，MA-136 按它分块均衡答案位置）。
  final int? seq;

  /// 知识点 id，等同 [id]；新代码写 [kpId] 以免和题号混用。
  String get kpId => id;

  /// 这道题自己的稳定题号：数据文件里的 id（[sourceId]）；数据没写时用「知识点｜题干」，
  /// 同一份数据每次加载都一样，换版本只换数据即可。
  String get itemId => sourceId ?? '$id|$prompt';

  bool get isFill => blanks != null;

  /// 选项 = 答案 + 干扰项（填空题没有选项）。
  List<String> get options => isFill ? const [] : [answer, ...distractors];
}

/// 判断填空作答：空数一致，且每空去掉首尾空白、全角数字转半角后与标准答案一致。
bool judgeFill(Unit01Item item, List<String> values) {
  final expected = item.blanks;
  if (expected == null || values.length != expected.length) return false;
  for (var i = 0; i < expected.length; i++) {
    if (normalizeFill(values[i]) != normalizeFill(expected[i])) return false;
  }
  return true;
}

/// 填空答案归一：去空白，全角数字转半角。
String normalizeFill(String s) {
  final b = StringBuffer();
  for (final c in s.trim().runes) {
    b.writeCharCode(c >= 0xFF10 && c <= 0xFF19 ? c - 0xFF10 + 0x30 : c);
  }
  return b.toString().replaceAll(RegExp(r'\s+'), '');
}

/// 判断作答是否正确：所选必须是该题选项之一，且与答案一致。
bool judgeChoice(Unit01Item item, String choice) {
  if (!item.options.contains(choice)) return false;
  return choice == item.answer;
}

/// knowledgePointId 格式校验统一在 catalog/kp_id.dart（MA-49-e）。

/// 界面上的选项顺序（MA-11-b 脚本化试玩发现：数据中答案都在第 1 项，
/// 按数据顺序显示时「总点第一个」即可全对）。按题干做确定性打乱：
/// 同一道题每次顺序相同，便于复现；不同题答案位置分散。
List<String> displayOptions(Unit01Item item) {
  final answerIndex = item.options.indexOf(item.answer);
  if (item.options.length < 2 || item.options.length > 6 || answerIndex < 0) {
    return item.options.toList();
  }
  // MA-93：改用共通 shuffleChoiceOptions（Web 与 VM 序列一致）。
  final shuffled = shuffleChoiceOptions(
    questionId: item.prompt,
    options: item.options,
    answerIndexes: [answerIndex],
  );
  // MA-136：纯随机在 500 题量级上位置占比会偏出 18%～32%。
  // 按题号尾数分块，每块 n 题内答案位置各出现一次（块内顺序由共通洗牌决定），
  // 答案与目标位置上的选项对调，其余顺序保持洗牌结果。
  final target = _balancedAnswerSlot(
    item.sourceId,
    item.seq,
    item.options.length,
  );
  final shown = shuffled.options.toList();
  if (target != null) {
    final at = shuffled.answerIndex;
    final tmp = shown[target];
    shown[target] = shown[at];
    shown[at] = tmp;
  }
  return shown;
}

/// 同一数据文件内按先后序号分块，每块 n 题内答案位置各出现一次。
/// 块内次序由共通洗牌按 题号前缀+块号 决定。缺题号或序号时返回 null。
int? _balancedAnswerSlot(String? id, int? seq, int n) {
  if (id == null || seq == null) return null;
  final prefix = id.replaceFirst(RegExp(r'\d+$'), '');
  final slots = shuffleChoiceOptions(
    questionId: '$prefix#${seq ~/ n}',
    options: [for (var i = 0; i < n; i++) '$i'],
    answerIndexes: const [0],
  ).order;
  return slots[seq % n];
}
