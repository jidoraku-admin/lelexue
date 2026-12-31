import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// CH-271：学页「方法」屏与课后要求、成片讲的要点一致（按课本课后要求为准）。
String _skill(int unit, int lesson) {
  final d = jsonDecode(
    File('assets/tongbian/g3a/chinese-learn-unit$unit.json').readAsStringSync(),
  ) as Map;
  final l = (d['lessons'] as List).cast<Map>().firstWhere(
    (x) => x['lesson'] == lesson,
  );
  return ((l['screens'] as List).cast<Map>().firstWhere(
        (s) => s['type'] == 'skill',
      ))['text']
      as String;
}

void main() {
  const want = <(int, int), List<String>>{
    (2, 4): ['景物', '注释'],
    (2, 5): ['多种方法', '上下文', '近义词', '反义词', '生活'],
    (6, 17): ['重要句子', '写得好的句子', '抄'],
    (7, 21): ['声音', '背下来'],
    (8, 23): ['文言文', '注释', '起因、经过、结果'],
    (8, 24): ['一定要争气', '什么情况', '怎么做'],
  };
  want.forEach((k, words) {
    test('第 ${k.$2} 课方法屏讲的是本课课后要点', () {
      final t = _skill(k.$1, k.$2);
      for (final w in words) {
        expect(t, contains(w), reason: '第${k.$2}课：$t');
      }
    });
  });

  test('旧的不对应要点不再出现在这几课的方法屏', () {
    expect(_skill(8, 23), isNot(contains('带着问题默读')));
    expect(_skill(8, 24), isNot(contains('让你感动')));
    expect(_skill(6, 17), isNot(contains('想象海边')));
    expect(_skill(2, 4), isNot(contains('多种方法')));
  });
}
