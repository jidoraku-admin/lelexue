// MA-135：第 5–7 单元题目核对修复防回归（第二批：i079 歧义、无效选项、a022 重复）。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

List<Map<String, dynamic>> _all(String file) {
  final json = jsonDecode(File('assets/pep/g3a/data/$file').readAsStringSync())
      as Map<String, dynamic>;
  return (json['items'] as List).cast<Map<String, dynamic>>();
}

Map<String, dynamic> _item(String file, String id) =>
    _all(file).firstWhere((i) => i['id'] == 'math.g3.v1.$id');

List<String> _opts(Map<String, dynamic> i) =>
    [for (final o in i['options'] as List) (o as Map)['text'] as String];

void main() {
  test('u07.i079 题干不再矛盾，答案仍是 1 个面', () {
    final i = _item('math-g3-unit07-items.json', 'u07.i079');
    expect((i['stem'] as Map)['text'], '正对着正方体的一个面看，能同时看到它的几个面？');
    expect(_opts(i)[(i['answer'] as Map)['index'] as int], '1 个面');
  });

  test('无效选项（分母 0、负数）已清除', () {
    for (final f in [
      'math-g3-unit06-apply-items.json',
      'math-g3-unit07-apply-items.json',
      'math-g3-unit07-items.json',
    ]) {
      for (final i in _all(f)) {
        for (final t in _opts(i)) {
          expect(RegExp(r'/0$').hasMatch(t), isFalse, reason: '$f $t');
          expect(t.startsWith('-'), isFalse, reason: '$f $t');
        }
      }
    }
    expect(_opts(_item('math-g3-unit06-apply-items.json', 'u06.a039')),
        contains('5/18'));
    expect(_opts(_item('math-g3-unit06-apply-items.json', 'u06.a042')),
        contains('5/20'));
    expect(_opts(_item('math-g3-unit07-items.json', 'u07.i038')),
        contains('3/14'));
    expect(_opts(_item('math-g3-unit07-apply-items.json', 'u07.a001')),
        contains('64'));
    expect(_opts(_item('math-g3-unit07-apply-items.json', 'u07.a002')),
        contains('88'));
  });

  test('u06.a022 与 u06.i020 不再重复', () {
    final a = _item('math-g3-unit06-apply-items.json', 'u06.a022');
    expect(([..._opts(a)]..sort()), ['2/9', '5/9', '7/9']);
    expect(_opts(a)[(a['answer'] as Map)['index'] as int], '7/9');
    final i = _item('math-g3-unit06-items.json', 'u06.i020');
    expect(([..._opts(i)]..sort()), isNot(equals([..._opts(a)]..sort())));
  });

  test('docs/data 副本与 assets 同源', () {
    for (final f in [
      'math-g3-unit06-apply-items.json',
      'math-g3-unit07-apply-items.json',
      'math-g3-unit07-items.json',
    ]) {
      expect(File('assets/pep/g3a/data/$f').readAsStringSync(),
          File('../../docs/data/$f').readAsStringSync());
    }
  });
}
