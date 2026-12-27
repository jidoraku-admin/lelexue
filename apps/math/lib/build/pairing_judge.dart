// 第 7 单元 R7「搭配树」判定与题目模型（MA-61；要求页 r07-final-map.md，T11）。
// product：两组对象各取一个搭配（上衣×裤子）；roundRobin：n 个队每两队比一场。
// 判定只比集合：摆出的搭配集合等于全集才算对；重复点不算，顺序无关。
import 'dart:convert';

import '../catalog/kp_id.dart';

const int pairingDefaultGroupSize = 5;

enum PairingMode { product, roundRobin }

/// 画面主题：clothes 衣裤帽；meal 主食×饮料（碗和杯）；lunch 主食×菜（碗和盘）。
enum PairingTheme { clothes, meal, lunch }

class PairingItem {
  const PairingItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.groupA,
    required this.groupB,
    required this.mode,
    this.groupC = const [],
    this.hint,
    this.theme = PairingTheme.clothes,
  });
  final String id;
  final String knowledgePointId;
  final String prompt;
  final List<String> groupA;

  /// roundRobin 模式下为空（两两都在 groupA 里）。
  final List<String> groupB;
  final PairingMode mode;
  final String? hint;
  final PairingTheme theme;

  /// product 模式下可选的第三组（帽子）；为空就是两组搭配。
  /// 三组时第二个下标编码为 j * groupC.length + k。
  final List<String> groupC;

  int get _cSize => groupC.isEmpty ? 1 : groupC.length;

  /// 第二个下标里取出裤子序号、帽子序号。
  int bottomOf(int code) => code ~/ _cSize;
  int hatOf(int code) => code % _cSize;

  /// 全部合法搭配：product 为 (i, j)，roundRobin 为 i<j 的 (i, j)。
  Set<(int, int)> get allPairs => {
    if (mode == PairingMode.product)
      for (var i = 0; i < groupA.length; i++)
        for (var j = 0; j < groupB.length * _cSize; j++) (i, j)
    else
      for (var i = 0; i < groupA.length; i++)
        for (var j = i + 1; j < groupA.length; j++) (i, j),
  };

  /// 把学生点的一对规整成合法形式；不合法（越界、自己和自己）返回 null。
  (int, int)? normalize((int, int) p) {
    if (mode == PairingMode.product) {
      if (p.$1 < 0 || p.$1 >= groupA.length) return null;
      if (p.$2 < 0 || p.$2 >= groupB.length * _cSize) return null;
      return p;
    }
    final a = p.$1 < p.$2 ? p.$1 : p.$2;
    final b = p.$1 < p.$2 ? p.$2 : p.$1;
    if (a == b || a < 0 || b >= groupA.length) return null;
    return (a, b);
  }
}

class PairingResult {
  const PairingResult({
    required this.correct,
    required this.missing,
    required this.invalid,
  });
  final bool correct;

  /// 还差几种、多点了几个不合法的；只用于方向提示，不泄露具体哪一种。
  final int missing;
  final int invalid;
}

PairingResult judgePairing(PairingItem item, Set<(int, int)> chosen) {
  final all = item.allPairs;
  final valid = <(int, int)>{};
  var invalid = 0;
  for (final p in chosen) {
    final n = item.normalize(p);
    if (n == null) {
      invalid++;
    } else {
      valid.add(n);
    }
  }
  final missing = all.difference(valid).length;
  return PairingResult(
    correct: missing == 0 && invalid == 0,
    missing: missing,
    invalid: invalid,
  );
}

List<String> _names(Object? raw, String id, String field, int min) {
  if (raw is! List || raw.length < min || raw.any((e) => e is! String)) {
    throw FormatException('$id：$field 须为至少 $min 个字符串的数组');
  }
  final list = raw.cast<String>();
  if (list.toSet().length != list.length) {
    throw FormatException('$id：$field 里有重复名称');
  }
  return list;
}

List<PairingItem> parsePairingItems(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
    throw const FormatException('根节点须含 items 数组');
  }
  final items = <PairingItem>[];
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
    if (e['itemType'] != 'math.build' || e['variant'] != 'pairing') {
      throw FormatException('$id：itemType 须为 math.build，variant 须为 pairing');
    }
    if (!seen.add(id)) throw FormatException('$id：id 重复');
    if (!isValidKnowledgePointId(kp)) {
      throw FormatException('$id：knowledgePoint 格式不合法');
    }
    final PairingMode mode;
    switch (e['mode']) {
      case 'product':
        mode = PairingMode.product;
      case 'roundRobin':
        mode = PairingMode.roundRobin;
      default:
        throw FormatException('$id：mode 须为 product 或 roundRobin');
    }
    final a = _names(e['groupA'], id, 'groupA', 2);
    final b = mode == PairingMode.product
        ? _names(e['groupB'], id, 'groupB', 1)
        : const <String>[];
    final c = mode == PairingMode.product && e['groupC'] != null
        ? _names(e['groupC'], id, 'groupC', 2)
        : const <String>[];
    items.add(
      PairingItem(
        id: id,
        knowledgePointId: kp,
        prompt: prompt,
        groupA: a,
        groupB: b,
        groupC: c,
        mode: mode,
        hint: e['hint'] as String?,
        theme: switch (e['theme']) {
          null || 'clothes' => PairingTheme.clothes,
          'meal' => PairingTheme.meal,
          'lunch' => PairingTheme.lunch,
          _ => throw FormatException('$id：theme 须为 clothes、meal 或 lunch'),
        },
      ),
    );
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}

int parsePairingGroupSize(String source) {
  final g = (jsonDecode(source) as Map<String, dynamic>)['groupSize'];
  if (g == null) return pairingDefaultGroupSize;
  if (g is! int || g <= 0) throw const FormatException('groupSize 须为正整数');
  return g;
}
