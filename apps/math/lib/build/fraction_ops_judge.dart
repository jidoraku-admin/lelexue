// 第 6 单元 R5「分数条拼板」判定与题目模型（MA-61；要求页 r05-fraction-strip.md）。
// 玩法：fraction_add_same（涂出两条之和）、fraction_sub_same（拿走几份看剩几份）、
// MA-199「分数条工坊」新增 fraction_fill_whole（再涂几份刚好满一整条）、fraction_order（三条同分母从短到长排）、
// fraction_verify（涂一涂验证同学的算式，对的点「对」、错的改对）；fraction_compare（三选一）保留解析但数据不再使用。
// 全程整数份数运算，不用浮点。
import 'dart:convert';

import '../catalog/kp_id.dart';

const int fractionOpsDefaultGroupSize = 5;
const int fractionOpsMinDenominator = 2;
const int fractionOpsMaxDenominator = 12;

enum FractionOpsMode { add, sub, compare, fillWhole, order, verify }

/// 比较题的结论：左条比右条 大于 / 小于 / 等于。
enum FractionCompare { greater, less, equal }

const Map<String, FractionOpsMode> _modeByVariant = {
  'fraction_add_same': FractionOpsMode.add,
  'fraction_sub_same': FractionOpsMode.sub,
  'fraction_compare': FractionOpsMode.compare,
  'fraction_fill_whole': FractionOpsMode.fillWhole,
  'fraction_order': FractionOpsMode.order,
  'fraction_verify': FractionOpsMode.verify,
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
    this.parts = const [],
    this.verifySub = false,
    this.claimNumerator = 0,
    this.claimDenominator = 0,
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

  /// order 题：三条同分母分数条各涂的份数（题面顺序，不是答案顺序）。
  final List<int> parts;

  /// verify 题：同学的算式是减法（否则为加法），算式为 a ± b = claimNumerator/claimDenominator。
  final bool verifySub;
  final int claimNumerator;
  final int claimDenominator;

  /// 涂色条一开始已涂的份数：加法/验算加法/拼成 1 为空条（拼成 1 时已涂 a 份），减法为 a 份。
  int get startShaded => switch (mode) {
    FractionOpsMode.sub => a,
    FractionOpsMode.verify => verifySub ? a : 0,
    FractionOpsMode.fillWhole => a,
    _ => 0,
  };

  /// 涂色题的目标涂色份数（比较、排序题无意义）。
  int get targetShaded => switch (mode) {
    FractionOpsMode.add => a + b,
    FractionOpsMode.fillWhole => denominator,
    FractionOpsMode.verify => verifySub ? a - b : a + b,
    _ => a - b,
  };

  /// verify 题：同学写的答案是否正确（整数比较）。
  bool get claimCorrect =>
      claimDenominator == denominator && claimNumerator == targetShaded;

  /// order 题：从短到长的下标顺序（份数相同按题面顺序，数据校验保证三条各不相同）。
  List<int> get orderAnswer {
    final idx = [0, 1, 2]..sort((x, y) => parts[x].compareTo(parts[y]));
    return idx;
  }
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

/// order 题：[picked] 为学生按先后选出的下标（从短到长）。
bool judgeFractionOrder(FractionOpsItem item, List<int> picked) {
  final ans = item.orderAnswer;
  if (picked.length != ans.length) return false;
  for (var i = 0; i < ans.length; i++) {
    if (picked[i] != ans[i]) return false;
  }
  return true;
}

/// verify 题：[shaded] 为学生验算涂出的份数，[saysRight] 为学生判断同学的答案「对」或「不对」。
/// 两件事都做对才算过：涂出正确份数，且判断与同学答案的实际对错一致。
bool judgeFractionVerify(FractionOpsItem item, int shaded, bool? saysRight) =>
    saysRight != null &&
    shaded == item.targetShaded &&
    saysRight == item.claimCorrect;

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
        '$id：itemType 须为 math.build，variant 须为 fraction_add_same/sub_same/fill_whole/order/verify',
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
    var parts = const <int>[];
    var verifySub = false;
    var claimN = 0;
    var claimD = 0;
    if (mode == FractionOpsMode.order) {
      final raw = e['parts'];
      if (raw is! List ||
          raw.length != 3 ||
          raw.any((x) => x is! int || x < 1 || x > d) ||
          raw.toSet().length != 3) {
        throw FormatException('$id：order 题 parts 须为 3 个互不相同的 1 到分母的整数');
      }
      parts = [for (final x in raw) x as int];
    } else {
      if (a is! int || a < 1 || a > d) {
        throw FormatException('$id：a 须为 1 到分母的整数');
      }
      if (mode != FractionOpsMode.fillWhole && (b is! int || b < 1 || b > d)) {
        throw FormatException('$id：b 须为 1 到分母的整数');
      }
    }
    final ai = a is int ? a : 0;
    final bi = b is int ? b : 0;
    if (mode == FractionOpsMode.add && ai + bi > d) {
      throw FormatException('$id：加法的和不能超过一整条');
    }
    if (mode == FractionOpsMode.sub && bi >= ai) {
      throw FormatException('$id：减数须小于被减数');
    }
    if (mode == FractionOpsMode.fillWhole && ai >= d) {
      throw FormatException('$id：拼成 1 题已涂的份数须小于一整条');
    }
    if (mode == FractionOpsMode.verify) {
      verifySub = e['op'] == 'sub';
      if (e['op'] != 'add' && e['op'] != 'sub') {
        throw FormatException('$id：verify 题 op 须为 add 或 sub');
      }
      final cn = e['claimNumerator'];
      final cd = e['claimDenominator'];
      if (cn is! int || cd is! int || cn < 1 || cd < 2) {
        throw FormatException('$id：verify 题须有 claimNumerator、claimDenominator');
      }
      claimN = cn;
      claimD = cd;
      if (verifySub ? bi >= ai : ai + bi > d) {
        throw FormatException('$id：verify 题的算式超出一整条或减数不小于被减数');
      }
    }
    items.add(
      FractionOpsItem(
        id: id,
        knowledgePointId: kp,
        prompt: prompt,
        mode: mode,
        denominator: d,
        a: ai,
        b: bi,
        hint: e['hint'] as String?,
        parts: parts,
        verifySub: verifySub,
        claimNumerator: claimN,
        claimDenominator: claimD,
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

/// 练习组数据校验（MA-199）：每满 [groupSize] 题为一组，每组至少 4 种操作。
/// 返回不合格组的说明；空表示通过。
List<String> checkFractionOpsGroups(
  List<FractionOpsItem> items,
  int groupSize,
) {
  final problems = <String>[];
  for (var s = 0; s + groupSize <= items.length; s += groupSize) {
    final kinds = {for (final i in items.sublist(s, s + groupSize)) i.mode};
    if (kinds.length < 4) {
      problems.add('第 ${s ~/ groupSize + 1} 组只有 ${kinds.length} 种操作，须至少 4 种');
    }
  }
  return problems;
}
