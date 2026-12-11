// 第 1 单元「观察物体」的判题（学科适配层，#3）。
// 不依赖共通 game kit（0010 第 6 条：框架验证前其他学科不采用），不计分。
import 'dart:math' show Random;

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

  /// 选项 = 答案 + 干扰项。
  List<String> get options => [answer, ...distractors];
}

/// 判断作答是否正确：所选必须是该题选项之一，且与答案一致。
bool judgeChoice(Unit01Item item, String choice) {
  if (!item.options.contains(choice)) return false;
  return choice == item.answer;
}

/// knowledgePointId 格式校验（共通 README §1.5）：`math.gN.vV.uUU.kSSS`。
final RegExp knowledgePointPattern = RegExp(
  r'^math\.g\d{1,2}\.v[12]\.u\d{2}\.k\d{3}$',
);

bool isValidKnowledgePointId(String id) => knowledgePointPattern.hasMatch(id);

/// 界面上的选项顺序（MA-11-b 脚本化试玩发现：数据中答案都在第 1 项，
/// 按数据顺序显示时「总点第一个」即可全对）。按题干做确定性打乱：
/// 同一道题每次顺序相同，便于复现；不同题答案位置分散。
List<String> displayOptions(Unit01Item item) {
  var seed = 17;
  for (final c in item.prompt.codeUnits) {
    seed = (seed * 31 + c) & 0x7fffffff;
  }
  return item.options.toList()..shuffle(Random(seed));
}
