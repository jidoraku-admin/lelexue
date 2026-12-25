// MA-136：真实题库上的选项位置占比（依据 question-audit-2026-12-25，PR #6781）。
// 不逐题改数据，运行时由共通 shuffleChoiceOptions 打乱（displayOptions，按题干做种子）。
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/judge.dart';

List<Unit01Item> _realChoiceItems() {
  final dir = Directory('assets/pep/g3a/data');
  final out = <Unit01Item>[];
  for (final f in dir.listSync().whereType<File>()) {
    if (!f.path.endsWith('-items.json')) continue;
    try {
      final src = f.readAsStringSync();
      final games = <String>{
        for (final e in (jsonDecode(src) as Map)['items'] as List)
          (e as Map)['itemType'].toString().substring('math.'.length),
      };
      out.addAll(parseUnit01Items(src, allowedGames: games));
    } on FormatException {
      continue; // 非选择题契约的游戏数据文件，不在本测试范围。
    }
  }
  return out.where((i) => !i.isFill).toList();
}

void main() {
  test('真实题库：选择题足量，显示后各位置占比在 各位置占比不偏离均值 4 个百分点（三选一约 29%～37%）', () {
    final items = _realChoiceItems();
    expect(items.length, greaterThanOrEqualTo(300));
    var checked = 0;
    for (final n in [3, 4]) {
      final group = items.where((i) => i.options.length == n).toList();
      if (group.length < 100) continue;
      checked++;
      final counts = List.filled(n, 0);
      for (final item in group) {
        final shown = displayOptions(item);
        expect(shown.toSet(), item.options.toSet(), reason: item.id);
        final at = shown.indexOf(item.answer);
        expect(at, isNonNegative, reason: item.id);
        counts[at]++;
      }
      for (var p = 0; p < n; p++) {
        final share = counts[p] / group.length;
        // ignore: avoid_print
        print('$n 选项 位置${p + 1}: ${counts[p]}/${group.length} = '
            '${(share * 100).toStringAsFixed(1)}%');
        expect(share, inInclusiveRange(1 / n - 0.04, 1 / n + 0.04),
            reason: '$n 选项第 ${p + 1} 位占比');
      }
    }
    expect(checked, greaterThan(0));
  });

  test('真实题库：显示顺序确实打乱了（答案不都在第 1 位）', () {
    final items = _realChoiceItems();
    final notFirst =
        items.where((i) => displayOptions(i).first != i.answer).length;
    expect(notFirst, greaterThan(items.length ~/ 2));
  });
}
