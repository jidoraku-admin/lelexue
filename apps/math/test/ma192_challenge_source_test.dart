// MA-192：「闯」不再和练习是同一盘题。
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/lesson_pages.dart';

String _src(int n, {int? group}) => jsonEncode({
  'groupSize': ?group,
  'items': [
    for (var i = 1; i <= n; i++) {'id': 'q$i'},
  ],
});

List<String> _ids(String s) => [
  for (final i in (jsonDecode(s) as Map)['items'] as List)
    (i as Map)['id'] as String,
];

void main() {
  test('题多：从练习那一组之后接着出，第一题不是练习的第一题', () {
    final r = rotateForChallenge(_src(8, group: 5));
    expect(_ids(r).first, 'q6');
    expect(_ids(r).toSet(), {for (var i = 1; i <= 8; i++) 'q$i'});
    expect((jsonDecode(r) as Map)['groupSize'], 5);
  });

  test('题不多：倒过来出，顺序和练习不同', () {
    final r = rotateForChallenge(_src(5));
    expect(_ids(r), ['q5', 'q4', 'q3', 'q2', 'q1']);
  });

  test('读不懂的数据原样返回，不抛错', () {
    expect(rotateForChallenge('not json'), 'not json');
    expect(rotateForChallenge('{"a":1}'), '{"a":1}');
    expect(rotateForChallenge(_src(1)), _src(1));
  });
}
