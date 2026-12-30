import 'dart:convert';

import 'package:lelexue_chemistry/content/chemistry_edition.dart';

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 走查 B3/B4：数据文件里的排序、搭建题必须挂进目录（playFiles），
/// 并且每题都能归到本单元的某一课（不落到「其他」区）。
void main() {
  final catalog = jsonDecode(
    File('assets/rj/g9a/data/chemistry_catalog.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final playFiles = catalog['playFiles'] as Map<String, dynamic>;
  final lessons = catalog['lessons'] as List;

  List<String> list(Object? v) => v == null
      ? []
      : v is String
      ? [v]
      : [for (final x in v as List) x as String];

  Set<String> playsOfUnit(int u) => {
    for (final l in lessons)
      if ((l['id'] as String).startsWith('u${u.toString().padLeft(2, '0')}.'))
        ...((l['plays'] as List?) ?? const []).cast<String>(),
  };

  for (final dataFile in [
    'chemistry_more_sort.json',
    'chemistry_unit2_sort.json',
    'chemistry_more_build.json',
    'chemistry_unit4_5_build.json',
    'chemistry_unit4_build.json',
    'chemistry_unit2_build.json',
  ]) {
    test('$dataFile 的每一题都挂进了对应单元并归到某一课', () {
      final path = 'assets/rj/g9a/data/$dataFile';
      final raw =
          jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
      final qs = (raw['sorts'] ?? raw['builds']) as List;
      for (final q in qs) {
        final id = q['id'] as String;
        final unit = int.parse(
          RegExp(r'\.u(\d\d)\.').firstMatch(id)!.group(1)!,
        );
        final f = playFiles['$unit'] as Map<String, dynamic>?;
        final mounted = [
          ...list(f?['sorts']),
          ...list(f?['builds']),
        ].map((p) => chemistryResolvePath(p)).toList();
        expect(mounted, contains(path), reason: '$id 所在文件没有挂到第 $unit 单元');
        final key = (q['title'] as String).split(' ').first;
        expect(
          playsOfUnit(unit),
          contains(key),
          reason: '$id（$key）没有归到第 $unit 单元的任何一课',
        );
      }
    });
  }
}
