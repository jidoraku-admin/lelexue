// MA-135：第 5–7 单元题目核对修复防回归（第三批：按第二轮结论 resolution-math.md 换题）。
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

String _correct(Map<String, dynamic> i) =>
    _opts(i)[(i['answer'] as Map)['index'] as int];

String _stem(Map<String, dynamic> i) => (i['stem'] as Map)['text'] as String;

void main() {
  test('超纲换题：u07.i087 / a071 / a072 / u06.i061 / u06.a012 / u05.i067', () {
    var i = _item('math-g3-unit07-items.json', 'u07.i087');
    expect(_stem(i), contains('298 × 2'));
    expect(_correct(i), '约 600');
    i = _item('math-g3-unit07-apply-items.json', 'u07.a071');
    expect(_stem(i), startsWith('3 支球队'));
    expect(_correct(i), '3');
    i = _item('math-g3-unit07-apply-items.json', 'u07.a072');
    expect(_stem(i), startsWith('4 个小朋友'));
    expect(_correct(i), '6');
    i = _item('math-g3-unit06-items.json', 'u06.i061');
    expect(_stem(i), contains('12 米'));
    expect(_correct(i), '3 米');
    i = _item('math-g3-unit06-apply-items.json', 'u06.a012');
    expect(_correct(i), '把整体平均分成 10 份');
    i = _item('math-g3-unit05-items.json', 'u05.i067');
    expect(_correct(i), '4 个');
  });

  test('课本没有的符号/术语已去掉：⊥、角的度数、垂直', () {
    expect(_opts(_item('math-g3-unit05-items.json', 'u05.i027')),
        isNot(contains('⊥')));
    expect(_opts(_item('math-g3-unit05-apply-items.json', 'u05.a022')),
        isNot(contains('角的度数')));
    final e = (_item('math-g3-unit05-items.json', 'u05.i036')['explanation']
        as Map)['text'] as String;
    expect(e.contains('垂直'), isFalse);
  });

  test('u06 分块拼分数：不再用比 1/2 大的异分母比较', () {
    final items = _all('math-g3-unit06-build-items.json');
    for (final id in ['u06.b005', 'u06.b006', 'u06.b013', 'u06.b014']) {
      final i = items.firstWhere((x) => x['id'] == 'math.g3.v1.$id');
      expect((i['prompt'] as String).contains('1/2'), isFalse, reason: id);
      expect((i['hint'] as String).contains('1/2'), isFalse, reason: id);
    }
  });

  test('u07.p002 三类搭配改两类午餐（课本只有两类搭配）', () {
    final p = _item('math-g3-unit07-pairing-items.json', 'u07.p002');
    expect(p.containsKey('groupC'), isFalse);
    expect(p['theme'], 'lunch');
    expect(p['groupA'], ['米饭', '面条']);
    expect(p['groupB'], ['青菜', '鸡蛋', '豆腐']);
  });
}
