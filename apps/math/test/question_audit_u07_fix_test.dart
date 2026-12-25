// MA-135：第 7 单元题目核对修复防回归（u07.a016、u07.i008 与 i012 口径）。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _item(String file, String id) {
  final json = jsonDecode(File('assets/pep/g3a/data/$file').readAsStringSync())
      as Map<String, dynamic>;
  return (json['items'] as List)
      .cast<Map<String, dynamic>>()
      .firstWhere((i) => i['id'] == id);
}

String _optText(Map<String, dynamic> item) {
  final idx = (item['answer'] as Map)['index'] as int;
  return ((item['options'] as List)[idx] as Map)['text'] as String;
}

void main() {
  test('u07.a016 题干与算式 72÷8×3=27 一致，不再出现“每人再买”', () {
    final i = _item('math-g3-unit07-apply-items.json', 'math.g3.v1.u07.a016');
    final stem = (i['stem'] as Map)['text'] as String;
    expect(stem, isNot(contains('再买')));
    expect(stem, contains('3 个人一共分到多少个'));
    expect(_optText(i), '27');
  });

  test('u07.i008 问百位上的数字，与 i012“几个百”口径不冲突', () {
    final i = _item('math-g3-unit07-items.json', 'math.g3.v1.u07.i008');
    expect((i['stem'] as Map)['text'], '4072 的百位上是几？');
    expect(_optText(i), '0');
    expect((i['explanation'] as Map)['text'], '4072 的百位上是 0。');
    final j = _item('math-g3-unit07-items.json', 'math.g3.v1.u07.i012');
    expect((j['stem'] as Map)['text'], contains('由几个百组成'));
    expect(_optText(j), '68');
  });

  test('docs/data 副本与 assets 同源', () {
    for (final f in [
      'math-g3-unit07-apply-items.json',
      'math-g3-unit07-items.json',
    ]) {
      expect(File('assets/pep/g3a/data/$f').readAsStringSync(),
          File('../../docs/data/$f').readAsStringSync());
    }
  });
}
