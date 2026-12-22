// PH-IN-39 R0：学习屏每个 simId 都有页面编码，且编码在 entry.dart 页面注册表中登记。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';

Set<String> _allSimIds() {
  final ids = <String>{};
  final re = RegExp(r'"simId":\s*"([^"]+)"');
  for (var ch = 1; ch <= 6; ch++) {
    final f = File('assets/pep/g8a/learn/ch0$ch.json');
    for (final m in re.allMatches(f.readAsStringSync())) {
      ids.add(m.group(1)!);
    }
  }
  return ids;
}

void main() {
  test('learn/ch01～ch06 每个 simId 都已接线（ch01_observation 内嵌除外）', () {
    final missing = _allSimIds()
        .where((id) => id != 'ch01_observation' && learnSimPageCode(id) == null)
        .toList();
    expect(missing, isEmpty);
  });

  test('注册的页面编码都在 entry.dart 页面注册表里', () {
    final entry = File('lib/entry.dart').readAsStringSync();
    for (final code in kLearnSimPages.values.toSet()) {
      expect(entry.contains("'$code':"), isTrue, reason: code);
    }
  });

  test('未登记的 simId 返回 null', () {
    expect(learnSimPageCode('no_such_sim'), isNull);
  });
}
