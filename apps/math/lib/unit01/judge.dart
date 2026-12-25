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
    this.imageAsset,
    this.blanks,
  });

  final String id;
  final String game;
  final String prompt;
  final String answer;
  final List<String> distractors;

  /// 答错后的观察角度提示（向导「视视」定稿文案，可为空）。
  final String? hint;

  /// 题干配图资源路径（可选，第 5、6 单元用）。
  final String? imageAsset;

  /// 填空题（math.apply_fill，MA-94）的标准答案，每个空一项；选择题为 null。
  /// 此时 [answer] 是各空用「、」连起来的展示文字，[distractors] 为空。
  final List<String>? blanks;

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
  if (item.options.length < 2 ||
      item.options.length > 6 ||
      answerIndex < 0) {
    return item.options.toList();
  }
  // MA-93：改用共通 shuffleChoiceOptions（Web 与 VM 序列一致）。
  return shuffleChoiceOptions(
    questionId: item.prompt,
    options: item.options,
    answerIndexes: [answerIndex],
  ).options;
}
