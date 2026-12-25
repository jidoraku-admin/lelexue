// MA-136：重复题防回归（question-audit-2026-12-25：R1、R2、u06.a022）。
// 同一单元内，题干相同且选项集合相同的两道题视为重复题。
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('真实题库：同单元无题干与选项集合都相同的重复题', () {
    final dups = <String>[];
    final seen = <String, String>{};
    for (final f in Directory('assets/pep/g3a/data').listSync().whereType<File>()) {
      if (!f.path.endsWith('-items.json')) continue;
      final m = RegExp(r'unit(\d+)').firstMatch(f.path);
      if (m == null) continue;
      final doc = jsonDecode(f.readAsStringSync());
      if (doc is! Map || doc['items'] is! List) continue;
      for (final e in doc['items'] as List) {
        if (e is! Map) continue;
        final s = e['stem'];
        final stem = (s is Map ? s['text'] : null)?.toString();
        final opts = e['options'];
        if (stem == null || opts is! List) continue;
        final texts = [for (final o in opts) (o is Map ? o['text'] : o).toString()]..sort();
        final key = '${m.group(1)}|$stem|${texts.join('|')}';
        final prev = seen[key];
        if (prev != null) dups.add('$prev == ${e['id']}');
        seen[key] = e['id'].toString();
      }
    }
    expect(dups, isEmpty);
  });
}
