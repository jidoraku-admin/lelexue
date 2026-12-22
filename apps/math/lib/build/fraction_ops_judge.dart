// 第 6 单元 R5「分数条拼板」判定与题目模型（MA-61；要求页 r05-fraction-strip.md）。
// 三种玩法：fraction_add_same（涂出两条之和）、fraction_sub_same（拿走几份看剩几份）、
// fraction_compare（两条并排，看谁长再选符号）。全程整数份数运算，不用浮点。
import 'dart:convert';

import '../catalog/kp_id.dart';

const int fractionOpsDefaultGroupSize = 5;
const int fractionOpsMinDenominator = 2;
const int fractionOpsMaxDenominator = 12;

enum FractionOpsMode { add, sub, compare }

/// 比较题的结论：左条比右条 大于 / 小于 / 等于。
enum FractionCompare { greater, less, equal }

const Map<String, FractionOpsMode> _modeByVariant = {
  'fraction_add_same': FractionOpsMode.add,
  'fraction_sub_same': FractionOpsMode.sub,
  'fraction_compare': FractionOpsMode.compare,
};

class FractionOpsItem {
  const FractionOpsItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.mode,
    required this.denominator,
    required this.a,
    required this.b,
    this.hint,
  });
  final String id;
  final String knowledgePointId;
  final String prompt;
  final FractionOpsMode mode;

  /// 分母：整体平均分成的份数。
  final int denominator;

  /// 第一条取的份数；加减法的被加数/被减数；比较时的左条。
  final int a;

  /// 第二条取的份数；加数/减数；比较时的右条。
  final int b;
  final String? hint;

  /// 加减题涂色条一开始已涂的份数：加法为空条，减法为 a 份。
  int get startShaded => mode == FractionOpsMode.sub ? a : 0;

  /// 加减题的目标涂色份数（比较题无意义）。
  int get targetShaded => mode == FractionOpsMode.add ? a + b : a - b;
}

class FractionOpsResult {
  const FractionOpsResult({required this.correct, required this.tooMany});
  final bool correct;

  /// 涂多了（只用于说「多了/少了」，不给数值）。
  final bool tooMany;
}

/// 比较结论由两条实际份数推出，不由页面写死。
FractionCompare compareFractions(FractionOpsItem item) {
  if (item.a > item.b) return FractionCompare.greater;
  if (item.a < item.b) return FractionCompare.less;
  return FractionCompare.equal;
}

/// 加减题：[shaded] 为学生当前涂色份数。空盘、超出整条都判错。
FractionOpsResult judgeFractionShade(FractionOpsItem item, int shaded) {
  final legal = shaded > 0 && shaded <= item.denominator;
  final ok = legal && shaded == item.targetShaded;
  return FractionOpsResult(correct: ok, tooMany: shaded > item.targetShaded);
}

/// 比较题：[choice] 为学生选的符号。
bool judgeFractionCompare(FractionOpsItem item, FractionCompare? choice) =>
    choice != null && choice == compareFractions(item);

List<FractionOpsItem> parseFractionOpsItems(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
    throw const FormatException('根节点须含 items 数组');
  }
  final items = <FractionOpsItem>[];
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
    final mode = _modeByVariant[e['variant']];
    if (e['itemType'] != 'math.build' || mode == null) {
      throw FormatException(
        '$id：itemType 须为 math.build，variant 须为 fraction_add_same/fraction_sub_same/fraction_compare',
      );
    }
    if (!seen.add(id)) throw FormatException('$id：id 重复');
    if (!isValidKnowledgePointId(kp)) {
      throw FormatException('$id：knowledgePoint 格式不合法');
    }
    // 不同分母不在本玩法范围：出现 denominatorB 即视为非法。
    if (e.containsKey('denominatorB')) {
      throw FormatException('$id：本玩法只支持同分母');
    }
    final d = e['denominator'];
    if (d is! int ||
        d < fractionOpsMinDenominator ||
        d > fractionOpsMaxDenominator) {
      throw FormatException(
        '$id：denominator 须为 $fractionOpsMinDenominator–$fractionOpsMaxDenominator 的整数',
      );
    }
    final a = e['a'];
    final b = e['b'];
    if (a is! int || b is! int || a < 1 || b < 1 || a > d || b > d) {
      throw FormatException('$id：a、b 须为 1 到分母的整数');
    }
    if (mode == FractionOpsMode.add && a + b > d) {
      throw FormatException('$id：加法的和不能超过一整条');
    }
    if (mode == FractionOpsMode.sub && b >= a) {
      throw FormatException('$id：减数须小于被减数');
    }
    items.add(
      FractionOpsItem(
        id: id,
        knowledgePointId: kp,
        prompt: prompt,
        mode: mode,
        denominator: d,
        a: a,
        b: b,
        hint: e['hint'] as String?,
      ),
    );
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}

int parseFractionOpsGroupSize(String source) {
  final g = (jsonDecode(source) as Map<String, dynamic>)['groupSize'];
  if (g == null) return fractionOpsDefaultGroupSize;
  if (g is! int || g <= 0) throw const FormatException('groupSize 须为正整数');
  return g;
}
