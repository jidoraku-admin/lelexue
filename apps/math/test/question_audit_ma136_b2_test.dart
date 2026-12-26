// MA-136：resolution-math.md B2 表（第 5–7 单元超纲「换」）防回归。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _item(String file, String id) {
  final json = jsonDecode(File('assets/pep/g3a/data/$file').readAsStringSync())
      as Map<String, dynamic>;
  return (json['items'] as List)
      .cast<Map<String, dynamic>>()
      .firstWhere((i) => i['id'] == 'math.g3.v1.$id');
}

String _stem(Map<String, dynamic> i) => (i['stem'] as Map)['text'] as String;
List<String> _opts(Map<String, dynamic> i) =>
    [for (final o in i['options'] as List) (o as Map)['text'] as String];
String _right(Map<String, dynamic> i) =>
    _opts(i)[(i['answer'] as Map)['index'] as int];
String _expl(Map<String, dynamic> i) =>
    (i['explanation'] as Map)['text'] as String;

void main() {
  test('第 5 单元：无「垂直」「⊥」「度数」，i067 改问几个角', () {
    expect(_expl(_item('math-g3-unit05-items.json', 'u05.i036')),
        isNot(contains('垂直')));
    expect(_opts(_item('math-g3-unit05-items.json', 'u05.i027')),
        isNot(contains('⊥')));
    expect(_opts(_item('math-g3-unit05-apply-items.json', 'u05.a022')),
        isNot(contains('角的度数')));
    final i = _item('math-g3-unit05-items.json', 'u05.i067');
    expect(_stem(i), '两条直线相交，一共组成了几个角？');
    expect(_right(i), '4 个');
  });

  test('第 6 单元：a012 问分母含义，i061 改为求一个数的几分之几', () {
    final a = _item('math-g3-unit06-apply-items.json', 'u06.a012');
    expect(_stem(a), contains('分母 10 表示什么'));
    expect(_right(a), '把整体平均分成 10 份');
    final i = _item('math-g3-unit06-items.json', 'u06.i061');
    expect(_stem(i), '一条丝带长 12 米，用去它的 1/4，用去多少米？');
    expect(_right(i), '3 米');
  });

  test('第 7 单元：循环赛只到 4 个对象，i087 改乘法估算', () {
    final a = _item('math-g3-unit07-apply-items.json', 'u07.a071');
    expect(_right(a), '3');
    expect(_stem(a), contains('3 支球队'));
    final b = _item('math-g3-unit07-apply-items.json', 'u07.a072');
    expect(_right(b), '6');
    expect(_stem(b), contains('4 个小朋友'));
    final e = _item('math-g3-unit07-items.json', 'u07.i087');
    expect(_stem(e), contains('298 × 2'));
    expect(_right(e), '约 600');
  });

  test('docs/data 副本与 assets 同源', () {
    for (final f in [
      'math-g3-unit05-items.json',
      'math-g3-unit05-apply-items.json',
      'math-g3-unit06-items.json',
      'math-g3-unit06-apply-items.json',
      'math-g3-unit07-items.json',
      'math-g3-unit07-apply-items.json',
    ]) {
      expect(File('assets/pep/g3a/data/$f').readAsStringSync(),
          File('../../docs/data/$f').readAsStringSync(),
          reason: f);
    }
  });
}
