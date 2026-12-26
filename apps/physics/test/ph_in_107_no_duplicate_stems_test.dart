// PH-IN-107：重复题防回归。第一章至第六章各题库（复习、boss、应用关、概念关）
// 中，去掉「灯灯：」前缀与空白后，不得出现同一题干。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ch01–ch06 题库内无重复题干', () {
    final seen = <String, List<String>>{};
    final files = Directory('assets/pep/g8a/data')
        .listSync()
        .whereType<File>()
        .where((f) => RegExp(r'/ch0[1-6][^/]*\.json$').hasMatch(f.path));
    for (final f in files) {
      final d = jsonDecode(f.readAsStringSync());
      if (d is! Map) continue;
      for (final k in ['items', 'questions']) {
        final list = d[k];
        if (list is! List) continue;
        for (var n = 0; n < list.length; n++) {
          final q = list[n];
          if (q is! Map) continue;
          final s = q['stem'] ?? q['prompt'];
          if (s is! String) continue;
          final key = s.replaceFirst('灯灯：', '').replaceAll(RegExp(r'\s'), '');
          final name = f.path.split('/').last;
          seen.putIfAbsent(key, () => []).add('$name#${q['id'] ?? n}');
        }
      }
    }
    final dups = seen.entries.where((e) => e.value.length > 1).toList();
    expect(
      dups,
      isEmpty,
      reason: dups.map((e) => '${e.value}: ${e.key}').join('\n'),
    );
  });
}
