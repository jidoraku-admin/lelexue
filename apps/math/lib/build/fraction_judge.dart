// 第 6 单元 B5「分块拼分数」判定与题目模型（MA-13，#3；设计见 docs/product/math-dragbuild-design.md 的 B5）。
// 部件：同一整体平均分成 N 份后的份块（同分母，N 取 2–8）；按所摆份数是否落在 [minCount, maxCount] 判定。
import 'dart:convert';

const int fractionMinDenominator = 2;
const int fractionMaxDenominator = 8;

class FractionItem {
  const FractionItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.denominator,
    required this.minCount,
    required this.maxCount,
    this.hint,
  });

  final String id;
  final String knowledgePointId;
  final String prompt;

  /// 平均分成的总份数（槽位数）。
  final int denominator;

  /// 允许摆出的份数区间（含端点）；精确题 min == max。
  final int minCount;
  final int maxCount;
  final String? hint;
}

class FractionResult {
  const FractionResult({required this.correct, required this.count});
  final bool correct;

  /// 学生当前摆出的份数；只用于「多了/少了」方向提示。
  final int count;
}

FractionResult judgeFraction(FractionItem item, int count) => FractionResult(
  correct:
      count >= item.minCount &&
      count <= item.maxCount &&
      count <= item.denominator,
  count: count,
);

final RegExp _kpPattern = RegExp(r'^math\.g\d{1,2}\.v[12]\.u\d{2}\.k\d{3}$');

/// 解析 math-g3-unit06-build-items.json。格式不合法抛 [FormatException]。
List<FractionItem> parseFractionItems(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
    throw const FormatException('根节点须含 items 数组');
  }
  final items = <FractionItem>[];
  final seen = <String>{};
  for (final e in decoded['items'] as List) {
    if (e is! Map<String, dynamic>) {
      throw const FormatException('每个 item 必须是对象');
    }
    final id = e['id'];
    final kp = e['knowledgePoint'];
    final prompt = e['prompt'];
    if (id is! String || kp is! String || prompt is! String) {
      throw const FormatException('id、knowledgePoint、prompt 必须是字符串');
    }
    if (e['itemType'] != 'math.build' || e['variant'] != 'B5') {
      throw FormatException('$id：itemType 须为 math.build，variant 须为 B5');
    }
    if (!seen.add(id)) throw FormatException('$id：id 重复');
    if (!_kpPattern.hasMatch(kp)) {
      throw FormatException('$id：knowledgePoint 格式不合法');
    }
    final d = e['denominator'];
    final mn = e['minCount'];
    final mx = e['maxCount'];
    if (d is! int || d < fractionMinDenominator || d > fractionMaxDenominator) {
      throw FormatException('$id：denominator 须为 2–8 的整数');
    }
    if (mn is! int || mx is! int || mn < 1 || mn > mx || mx > d) {
      throw FormatException(
        '$id：份数区间须满足 1 ≤ minCount ≤ maxCount ≤ denominator',
      );
    }
    items.add(
      FractionItem(
        id: id,
        knowledgePointId: kp,
        prompt: prompt,
        denominator: d,
        minCount: mn,
        maxCount: mx,
        hint: e['hint'] as String?,
      ),
    );
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}
