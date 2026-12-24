// 第 4 单元 R1「数位竖式十换一」判定与题目模型（S-64-a 试点；要求页 apps/math/docs/round2/briefs/r01-digit-place-regroup.md）。
// 数位下标从 0 起：0 个位、1 十位、2 百位、3 千位。
// 玩法：被乘数每一位是一组块，学生在该位摆「乘数」组；某位满十块时，亲手把十块合成高一位的一块。
// 判定：各位块数等于积的各位，且需要进位的位都做过合成；只摆对数字、不合成也判错。
import 'dart:convert';

import '../catalog/kp_id.dart';

/// 数位上限：千位（被乘数最多三位，积最多四位）。
const int placeValueMaxPlaces = 4;

/// 一组默认题数（不累七条第 1 条）。
const int placeValueDefaultGroupSize = 5;

class PlaceValueItem {
  const PlaceValueItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.multiplicand,
    required this.multiplier,
    required this.blocksPerPlace,
    required this.carryPlaces,
    required this.target,
    this.hint,
  });

  final String id;
  final String knowledgePointId;
  final String prompt;
  final int multiplicand;
  final int multiplier;

  /// 被乘数各位的数字（个位在前），即每一组在这一位放几块。
  final List<int> blocksPerPlace;

  /// 需要合成（满十进一）的数位，个位为 0。
  final List<int> carryPlaces;

  /// 积的各位（个位在前）。
  final List<int> target;
  final String? hint;
}

class PlaceValueResult {
  const PlaceValueResult({required this.correct, required this.needMergeAt});
  final bool correct;

  /// 还满十块、该合成却没合成的数位（只用于「这一位够十个了，能换吗」提示）。
  final List<int> needMergeAt;
}

/// 把非负整数拆成各位数字，个位在前；0 得 [0]。
List<int> placeDigits(int n) {
  if (n == 0) return const [0];
  final d = <int>[];
  for (var v = n; v > 0; v ~/= 10) {
    d.add(v % 10);
  }
  return d;
}

/// 竖式逐位相乘时真正发生进位的数位。
List<int> carryPlacesOf(int multiplicand, int multiplier) {
  final out = <int>[];
  var carry = 0;
  final digits = placeDigits(multiplicand);
  for (var i = 0; i < digits.length; i++) {
    final sum = digits[i] * multiplier + carry;
    if (sum >= 10) out.add(i);
    carry = sum ~/ 10;
  }
  return out;
}

/// [placedByPlace]：各数位现有块数；[mergedPlaces]：做过合成的数位（可重复）。
PlaceValueResult judgePlaceValue(
  PlaceValueItem item,
  Map<int, int> placedByPlace,
  List<int> mergedPlaces,
) {
  final full = [
    for (final e in placedByPlace.entries)
      if (e.value >= 10) e.key,
  ]..sort();
  final legal = placedByPlace.entries.every(
    (e) => e.key >= 0 && e.key < placeValueMaxPlaces && e.value >= 0,
  );
  var digitsOk = legal && placedByPlace.isNotEmpty;
  for (var i = 0; i < placeValueMaxPlaces && digitsOk; i++) {
    final want = i < item.target.length ? item.target[i] : 0;
    if ((placedByPlace[i] ?? 0) != want) digitsOk = false;
  }
  final merged = mergedPlaces.toSet();
  final missing = [
    for (final p in item.carryPlaces)
      if (!merged.contains(p)) p,
  ];
  final extra = merged.difference(item.carryPlaces.toSet()).isNotEmpty;
  return PlaceValueResult(
    correct: digitsOk && missing.isEmpty && !extra,
    needMergeAt: full.isNotEmpty ? full : (digitsOk ? missing : const []),
  );
}

/// 解析 math-g3-unit04-place-value-items.json。格式不合法抛 [FormatException]。
List<PlaceValueItem> parsePlaceValueItems(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
    throw const FormatException('根节点须含 items 数组');
  }
  final items = <PlaceValueItem>[];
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
    if (e['itemType'] != 'math.build' || e['variant'] != 'place_value') {
      throw FormatException(
        '$id：itemType 须为 math.build，variant 须为 place_value',
      );
    }
    if (!seen.add(id)) throw FormatException('$id：id 重复');
    if (!isValidKnowledgePointId(kp)) {
      throw FormatException('$id：knowledgePoint 格式不合法');
    }
    final a = e['multiplicand'];
    final b = e['multiplier'];
    if (a is! int || a < 0 || a > 999 || b is! int || b < 0 || b > 9) {
      throw FormatException('$id：被乘数须为 0～999、乘数须为 0～9 的整数');
    }
    final blocks = _ints(e['blocksPerPlace'], id, 'blocksPerPlace');
    final carry = _ints(e['carryPlaces'], id, 'carryPlaces');
    final target = _ints(e['target'], id, 'target');
    if (!_same(blocks, placeDigits(a))) {
      throw FormatException('$id：blocksPerPlace 须为被乘数各位（个位在前）');
    }
    if (!_same(target, placeDigits(a * b))) {
      throw FormatException('$id：target 须为积的各位（个位在前）');
    }
    if (!_same(carry, carryPlacesOf(a, b))) {
      throw FormatException('$id：carryPlaces 与实际进位不一致');
    }
    if (target.length > placeValueMaxPlaces) {
      throw FormatException('$id：积超过 $placeValueMaxPlaces 位');
    }
    items.add(
      PlaceValueItem(
        id: id,
        knowledgePointId: kp,
        prompt: prompt,
        multiplicand: a,
        multiplier: b,
        blocksPerPlace: blocks,
        carryPlaces: carry,
        target: target,
        hint: e['hint'] as String?,
      ),
    );
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}

/// 根节点 groupSize；缺省 5。
int parsePlaceValueGroupSize(String source) {
  final g = (jsonDecode(source) as Map<String, dynamic>)['groupSize'];
  if (g == null) return placeValueDefaultGroupSize;
  if (g is! int || g <= 0) throw const FormatException('groupSize 须为正整数');
  return g;
}

List<int> _ints(Object? v, String id, String name) {
  if (v is! List || v.any((x) => x is! int || x < 0)) {
    throw FormatException('$id：$name 须为非负整数列表');
  }
  return v.cast<int>();
}

bool _same(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
