// MA-135：u07.t001–t005 拼板去掉「面积」，改挂 k001 多位数乘一位数（第二轮结论）。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('u07 拼板 5 题不含面积表述且挂 u07.k001，块总格数等于目标格数', () {
    final json = jsonDecode(File(
                'assets/pep/g3a/data/math-g3-unit07-tile-items.json')
            .readAsStringSync())
        as Map<String, dynamic>;
    final items = (json['items'] as List).cast<Map<String, dynamic>>();
    expect(items.length, 5);
    int cells(List l) =>
        l.fold<int>(0, (s, r) => s + '#'.allMatches(r as String).length);
    for (final i in items) {
      final text = '${i['prompt']}${i['hint']}';
      expect(text, isNot(contains('面积')));
      expect(text, isNot(contains('盖')));
      expect(i['knowledgePoint'], 'math.g3.v1.u07.k001');
      final pieceCells = (i['pieces'] as List)
          .fold<int>(0, (s, p) => s + cells((p as Map)['shape'] as List));
      expect(pieceCells, cells(i['target'] as List), reason: '${i['id']}');
    }
  });
}
