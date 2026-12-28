// 第 2 单元 R2「算式拆解台」判定与题目模型（MA-61；要求页 apps/math/docs/round2/briefs/r02-expression-bench.md）。
// 算式由 tokens（数、运算符交替）给出；运算符按出现次序编号 0..n-1。
// 学生排运算的先后（order）、选括号位置（parens），判定只看这两样；执行结果由 [traceSteps] 机械算出，页面不重复算术。
import 'dart:convert';

import '../catalog/kp_id.dart';

const List<String> exprOperators = ['+', '-', '×', '÷'];
const int exprDefaultGroupSize = 5;

/// 括号圈住的操作数范围（含两端，操作数编号 0..n）。
class ParenSpan {
  const ParenSpan(this.start, this.end);
  final int start;
  final int end;

  @override
  bool operator ==(Object other) =>
      other is ParenSpan && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}

/// 执行一步：第 [opIndex] 个运算符，左右两个当前值与结果。
class ExprStepLine {
  const ExprStepLine(this.opIndex, this.left, this.op, this.right, this.value);
  final int opIndex;
  final int left;
  final String op;
  final int right;
  final int value;

  String get text => '$left ${op == '-' ? '−' : op} $right = $value';
}

class ExprItem {
  const ExprItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.tokens,
    required this.order,
    required this.steps,
    this.parens,
    this.askParens = false,
    this.equivalentOrders = const [],
    this.hint,
  });

  final String id;
  final String knowledgePointId;
  final String prompt;

  /// 数与运算符交替：['8','+','2','×','3']。
  final List<String> tokens;

  /// 括号位置；null 表示不加括号。
  final ParenSpan? parens;

  /// 本题是否让学生选括号（括号题为 true）。
  final bool askParens;

  /// 正确运算次序（运算符编号）。
  final List<int> order;

  /// 同级运算中等价的其他次序。
  final List<List<int>> equivalentOrders;

  /// 按 [order] 执行时每步的结果。
  final List<int> steps;
  final String? hint;

  int get operandCount => (tokens.length + 1) ~/ 2;
  int get opCount => operandCount - 1;
  int operand(int i) => int.parse(tokens[2 * i]);
  String operatorAt(int k) => tokens[2 * k + 1];

  /// 运算牌上的文字：该运算符在原式中的左右邻居；
  /// 括号圈住的一段在牌上写成整体，例如 (8 + 2) × 3，不再只写 2 × 3。
  String cardLabel(int k, {ParenSpan? parens}) {
    String sym(int i) => operatorAt(i) == '-' ? '−' : operatorAt(i);
    String group(ParenSpan p) {
      final b = StringBuffer('(');
      for (var i = p.start; i <= p.end; i++) {
        b.write(tokens[2 * i]);
        if (i < p.end) b.write(' ${sym(i)} ');
      }
      return (b..write(')')).toString();
    }

    var left = tokens[2 * k];
    var right = tokens[2 * k + 2];
    // 牌面只写原式里该运算符左右的数，不替学生算好：
    // 写成「8 + 6」「14 − 4」会把正确次序直接亮在牌上（MA-192）。
    final p = parens;
    if (p != null) {
      if (k == p.end) left = group(p);
      if (k + 1 == p.start) right = group(p);
    }
    return '$left ${sym(k)} $right';
  }

  /// 带括号的算式文字（用于题面展示）。
  String formula({ParenSpan? withParens, bool useItemParens = false}) {
    final p = useItemParens ? parens : withParens;
    final b = StringBuffer();
    for (var i = 0; i < operandCount; i++) {
      if (p != null && p.start == i) b.write('(');
      b.write(tokens[2 * i]);
      if (p != null && p.end == i) b.write(')');
      if (i < opCount) {
        b.write(' ${operatorAt(i) == '-' ? '−' : operatorAt(i)} ');
      }
    }
    return b.toString();
  }
}

/// 运算牌在「牌堆」里的摆放次序：按题目固定（同一题每次一样），但不等于正确次序，
/// 学生不能照着从左到右点牌就过关（MA-192）。
List<int> exprDisplayOrder(ExprItem item) {
  final n = item.opCount;
  final base = [for (var k = 0; k < n; k++) k];
  if (n < 2) return base;
  var seed = item.id.codeUnits.fold<int>(
    7,
    (a, c) => (a * 31 + c) & 0x7fffffff,
  );
  bool bad(List<int> l, bool strict) =>
      _sameList(l, item.order) ||
      (strict && item.equivalentOrders.any((e) => _sameList(l, e)));
  // 先找「既不是正解也不是等价次序」的摆法；找不到（如两步同级、哪种都算对）再只避开正解。
  for (var attempt = 0; attempt < 48; attempt++) {
    final l = [...base];
    for (var i = n - 1; i > 0; i--) {
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      final j = seed % (i + 1);
      final t = l[i];
      l[i] = l[j];
      l[j] = t;
    }
    if (!bad(l, attempt < 24)) return l;
  }
  return [...base.reversed];
}

class ExprResult {
  const ExprResult({
    required this.correct,
    required this.parensCorrect,
    required this.firstWrongStep,
  });
  final bool correct;
  final bool parensCorrect;

  /// 次序里第一个与正确次序（取最接近的一种）对不上的步号（从 0 起）；次序正确或括号错时为 null。
  final int? firstWrongStep;
}

bool _sameList(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// 判定：括号位置与运算次序。次序只认 order 与 equivalentOrders。
ExprResult judgeExpr(
  ExprItem item,
  List<int> chosenOrder,
  ParenSpan? chosenParens,
) {
  final parensOk = !item.askParens || item.parens == chosenParens;
  final accepted = [item.order, ...item.equivalentOrders];
  final orderOk = accepted.any((o) => _sameList(o, chosenOrder));
  int? firstWrong;
  if (!orderOk) {
    var best = 0;
    for (final o in accepted) {
      var n = 0;
      while (n < o.length && n < chosenOrder.length && o[n] == chosenOrder[n]) {
        n++;
      }
      if (n > best) best = n;
    }
    firstWrong = best;
  }
  return ExprResult(
    correct: parensOk && orderOk,
    parensCorrect: parensOk,
    firstWrongStep: parensOk ? firstWrong : null,
  );
}

/// 机械执行：按 [order] 逐个把运算符两边当前的值合并。
/// 次序不是全排列、出现除不尽、负数中间结果时返回 null。括号只影响判定，不影响机械执行。
List<ExprStepLine>? traceSteps(ExprItem item, List<int> order) {
  if (order.length != item.opCount) return null;
  if (order.toSet().length != order.length ||
      order.any((k) => k < 0 || k >= item.opCount)) {
    return null;
  }
  final vals = [for (var i = 0; i < item.operandCount; i++) item.operand(i)];
  final ops = [for (var k = 0; k < item.opCount; k++) k];
  final lines = <ExprStepLine>[];
  for (final k in order) {
    final p = ops.indexOf(k);
    final a = vals[p];
    final b = vals[p + 1];
    final op = item.operatorAt(k);
    int v;
    switch (op) {
      case '+':
        v = a + b;
      case '-':
        v = a - b;
        if (v < 0) return null;
      case '×':
        v = a * b;
      case '÷':
        if (b == 0 || a % b != 0) return null;
        v = a ~/ b;
      default:
        return null;
    }
    lines.add(ExprStepLine(k, a, op, b, v));
    vals[p] = v;
    vals.removeAt(p + 1);
    ops.removeAt(p);
  }
  return lines;
}

/// 每步结果；次序不合法抛 [FormatException]。
List<int> evaluateSteps(ExprItem item, List<int> order) {
  final t = traceSteps(item, order);
  if (t == null) throw FormatException('${item.id}：次序 $order 无法逐步算出');
  return [for (final l in t) l.value];
}

int _precedence(String op) => (op == '×' || op == '÷') ? 2 : 1;

/// 数据里的次序须合规：括号内先算；同一层里先乘除后加减。
bool _isLegalOrder(ExprItem item, List<int> order) {
  final done = <int>{};
  for (final k in order) {
    final p = item.parens;
    if (p != null) {
      final inside = [for (var i = p.start; i < p.end; i++) i];
      final insideLeft = inside.where((i) => !done.contains(i)).toList();
      if (insideLeft.isNotEmpty) {
        if (!insideLeft.contains(k)) return false;
        final top = insideLeft
            .map((i) => _precedence(item.operatorAt(i)))
            .reduce((a, b) => a > b ? a : b);
        if (_precedence(item.operatorAt(k)) != top) return false;
        done.add(k);
        continue;
      }
    }
    final left = [
      for (var i = 0; i < item.opCount; i++)
        if (!done.contains(i)) i,
    ];
    final top = left
        .map((i) => _precedence(item.operatorAt(i)))
        .reduce((a, b) => a > b ? a : b);
    if (_precedence(item.operatorAt(k)) != top) return false;
    done.add(k);
  }
  return true;
}

/// 根节点 groupSize；缺省 5。
int parseExprGroupSize(String source) {
  final g = (jsonDecode(source) as Map<String, dynamic>)['groupSize'];
  if (g == null) return exprDefaultGroupSize;
  if (g is! int || g <= 0) throw const FormatException('groupSize 须为正整数');
  return g;
}

List<int> _intList(Object? v, String id, String name) {
  if (v is! List || v.any((e) => e is! int)) {
    throw FormatException('$id：$name 须为整数数组');
  }
  return v.cast<int>();
}

/// 解析 math-g3-unit02-expr-items.json。格式不合法抛 [FormatException]。
List<ExprItem> parseExprItems(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
    throw const FormatException('根节点须含 items 数组');
  }
  final items = <ExprItem>[];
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
    if (e['itemType'] != 'math.build' || e['variant'] != 'expr_order') {
      throw FormatException('$id：itemType 须为 math.build，variant 须为 expr_order');
    }
    if (!seen.add(id)) throw FormatException('$id：id 重复');
    if (!isValidKnowledgePointId(kp)) {
      throw FormatException('$id：knowledgePoint 格式不合法');
    }
    final tokens = e['tokens'];
    if (tokens is! List ||
        tokens.any((t) => t is! String) ||
        tokens.length < 5 ||
        tokens.length.isEven) {
      throw FormatException('$id：tokens 须为数与运算符交替、至少两个运算符');
    }
    final tk = tokens.cast<String>();
    for (var i = 0; i < tk.length; i++) {
      final ok = i.isEven
          ? int.tryParse(tk[i]) != null && int.parse(tk[i]) >= 0
          : exprOperators.contains(tk[i]);
      if (!ok) throw FormatException('$id：tokens[$i]=${tk[i]} 不合法');
    }
    final opCount = (tk.length - 1) ~/ 2;
    ParenSpan? parens;
    final rawParens = e['parens'];
    if (rawParens != null) {
      if (rawParens is! Map<String, dynamic> ||
          rawParens['start'] is! int ||
          rawParens['end'] is! int) {
        throw FormatException('$id：parens 须为 {start,end}');
      }
      parens = ParenSpan(rawParens['start'] as int, rawParens['end'] as int);
      if (parens.start < 0 ||
          parens.end <= parens.start ||
          parens.end > opCount ||
          (parens.start == 0 && parens.end == opCount)) {
        throw FormatException('$id：括号范围不合法');
      }
    }
    final askParens = e['askParens'] ?? (parens != null);
    if (askParens is! bool) throw FormatException('$id：askParens 须为布尔');
    if (parens != null && !askParens) {
      throw FormatException('$id：有括号的题必须让学生选括号');
    }
    final order = _intList(e['order'], id, 'order');
    final equivalent = <List<int>>[];
    final rawEq = e['equivalentOrders'];
    if (rawEq != null) {
      if (rawEq is! List) throw FormatException('$id：equivalentOrders 须为数组');
      for (final o in rawEq) {
        equivalent.add(_intList(o, id, 'equivalentOrders'));
      }
    }
    final steps = _intList(e['steps'], id, 'steps');
    final hint = e['hint'];
    if (hint != null && hint is! String) {
      throw FormatException('$id：hint 须为字符串');
    }
    final item = ExprItem(
      id: id,
      knowledgePointId: kp,
      prompt: prompt,
      tokens: tk,
      order: order,
      steps: steps,
      parens: parens,
      askParens: askParens,
      equivalentOrders: equivalent,
      hint: hint as String?,
    );
    final trace = traceSteps(item, order);
    if (trace == null) {
      throw FormatException('$id：order 无法逐步算出（除不尽、负数或不是全排列）');
    }
    if (!_sameList(steps, [for (final l in trace) l.value])) {
      throw FormatException('$id：steps 与按 order 算出的结果不一致');
    }
    if (!_isLegalOrder(item, order)) {
      throw FormatException('$id：order 不符合括号或先乘除后加减');
    }
    for (final o in equivalent) {
      final t = traceSteps(item, o);
      if (t == null || t.last.value != steps.last || !_isLegalOrder(item, o)) {
        throw FormatException('$id：equivalentOrders 含不合规或结果不同的次序');
      }
    }
    items.add(item);
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}
