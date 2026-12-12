// 第 6 单元 B5「分块拼分数」判定与题目模型（MA-13，#3；设计见 docs/product/math-dragbuild-design.md 的 B5）。
// 部件：同一整体平均分成 N 份后的「份块」（同分母，N 取 2–8）；按所摆份数判定。
import 'dart:convert';

const int fractionMinDenominator = 2;
const int fractionMaxDenominator = 8;

class FractionItem {
  const FractionItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.denominator,
    this.exact,
    this.minParts,
    this.maxParts,
    this.hint,
  });

  final String id;
  final String knowledgePointId;
  final String prompt;

  /// 整体平均分成几份（2–8）；槽位数等于该值。
  final int denominator;

  /// 目标：摆出恰好 [exact] 份；或份数落在 [minParts]–[maxParts]（含）之间。
  final int? exact;
  final int? minParts;
  final int? maxParts;
  final String? hint;
}

class FractionResult {
  const FractionResult({required this.correct, required this.count});
  final bool correct;

  /// 学生当前摆出的份数；只用于「多了/少了」方向提示，不显示目标值。
  final int count;
}

/// [count] 为学生摆出的份块数。为 0 或超过总份数一律判错。
FractionResult judgeFraction(FractionItem item, int count) {
  var ok = count > 0 && count <= item.denominator;
  if (ok) {
    if (item.exact != null) {
      ok = count == item.exact;
    } else {
      ok =
          count >= (item.minParts ?? 1) &&
          count <= (item.maxParts ?? item.denominator);
    }
  }
  return FractionResult(correct: ok, count: count);
}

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
    if (d is! int || d < fractionMinDenominator || d > fractionMaxDenominator) {
      throw FormatException('$id：denominator 须为 2–8 的整数');
    }
    final exact = e['exact'];
    final lo = e['minParts'];
    final hi = e['maxParts'];
    if ((exact != null) == (lo != null || hi != null)) {
      throw FormatException('$id：exact 与 minParts/maxParts 必须二选一');
    }
    if (exact != null && (exact is! int || exact < 1 || exact > d)) {
      throw FormatException('$id：exact 须在 1–denominator 之间');
    }
    if (exact == null) {
      final l = lo ?? 1;
      final h = hi ?? d;
      if (l is! int || h is! int || l < 1 || h > d || l > h) {
        throw FormatException('$id：minParts/maxParts 范围不合法');
      }
    }
    items.add(
      FractionItem(
        id: id,
        knowledgePointId: kp,
        prompt: prompt,
        denominator: d,
        exact: exact as int?,
        minParts: lo as int?,
        maxParts: hi as int?,
        hint: e['hint'] as String?,
      ),
    );
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}
