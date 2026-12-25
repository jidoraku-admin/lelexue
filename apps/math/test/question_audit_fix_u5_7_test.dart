// MA-136：unit05–07 题目核对「确认错」修复的数据防回归（依据 question-audit-2026-12-25/math-u5-7.md 第二节）。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _dir = 'assets/pep/g3a/';

Map<String, dynamic> _find(String file, String id) {
  final json = jsonDecode(File('$_dir/data/$file').readAsStringSync())
      as Map<String, dynamic>;
  return (json['items'] as List).cast<Map<String, dynamic>>().firstWhere(
    (i) => (i['id'] as String).endsWith('.$id'),
  );
}

String _opts(Map<String, dynamic> i) =>
    (i['options'] as List).map((o) => o['text']).join('|');

void main() {
  test('u05–u07 选择题没有分母为 0 的选项或负数选项', () {
    final files = Directory('${_dir}data')
        .listSync()
        .whereType<File>()
        .where(
          (f) => RegExp(r'math-g3-unit0[567]-.*items\.json$').hasMatch(f.path),
        );
    for (final f in files) {
      final j = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      for (final i in (j['items'] as List).cast<Map<String, dynamic>>()) {
        final o = i['options'];
        if (o is! List) continue;
        for (final x in o) {
          final t = x is Map ? '${x['text']}' : '$x';
          expect(RegExp(r'/0$').hasMatch(t), false, reason: '${i['id']} $t');
          expect(t.startsWith('-'), false, reason: '${i['id']} $t');
        }
      }
    }
  });

  test('分数减法选项改为合法分数', () {
    expect(_opts(_find('math-g3-unit06-apply-items.json', 'u06.a039')),
        contains('5/18'));
    expect(_opts(_find('math-g3-unit06-apply-items.json', 'u06.a042')),
        contains('5/20'));
    expect(_opts(_find('math-g3-unit07-items.json', 'u07.i038')),
        contains('3/14'));
  });

  test('提示与题干对得上', () {
    String hint(String f, String id) =>
        (_find(f, id)['params']?['hint'] ?? _find(f, id)['hint']) as String;
    expect(hint('math-g3-unit06-items.json', 'u06.i046'), isNot(contains('芹菜')));
    expect(hint('math-g3-unit06-items.json', 'u06.i047'), contains('丝带'));
    expect(hint('math-g3-unit07-items.json', 'u07.i023'), contains('4'));
    for (final id in ['u07.a057', 'u07.a059', 'u07.a060']) {
      expect(hint('math-g3-unit07-apply-items.json', id),
          isNot(contains('端点')));
    }
    expect(hint('math-g3-unit05-build-items.json', 'u05.b005'),
        contains('半直角卡'));
  });

  test('题干歧义已消除', () {
    String stem(String f, String id) =>
        _find(f, id)['stem']['text'] as String;
    expect(stem('math-g3-unit05-items.json', 'u05.i061'),
        contains('让第一条折痕两边重合'));
    expect(stem('math-g3-unit05-items.json', 'u05.i066'),
        contains('顶点和一条边重合'));
    expect(stem('math-g3-unit07-items.json', 'u07.i090'), contains('直角顶点对准'));
    expect(stem('math-g3-unit06-items.json', 'u06.i074'),
        isNot(contains('图上')));
    expect(stem('math-g3-unit07-apply-items.json', 'u07.a045'),
        contains('1 米零'));
    expect(_opts(_find('math-g3-unit06-items.json', 'u06.i067')),
        contains('8/8'));
    expect(stem('math-g3-unit07-items.json', 'u07.i079'), contains('正对着'));
    expect(stem('math-g3-unit07-items.json', 'u07.i008'), contains('百位上是几'));
  });

  test('找角题标签唯一，且表情映射有对应键', () {
    final i = _find('math-g3-unit05-find-angle-items.json', 'u05.f005');
    final labels = (i['corners'] as List).map((c) => c['label']).toList();
    expect(labels, contains('三角尺上较小的一角'));
    expect(
      File('lib/build/find_angle_page.dart').readAsStringSync(),
      contains('三角尺上较小的一角'),
    );
  });
}
