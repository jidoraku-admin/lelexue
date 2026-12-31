import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// CH-275：第 3/8/21 课方法屏讲到课后要求的具体做法（问谁、怎样问；说印象；阅读链接）。
Map _lesson(int unit, int lesson) {
  final d = jsonDecode(
    File('assets/tongbian/g3a/chinese-learn-unit$unit.json').readAsStringSync(),
  ) as Map;
  return (d['lessons'] as List).cast<Map>().firstWhere(
    (x) => x['lesson'] == lesson,
  );
}

String _skill(int unit, int lesson) =>
    ((_lesson(unit, lesson)['screens'] as List).cast<Map>().firstWhere(
          (s) => s['type'] == 'skill',
        ))['text']
        as String;

void main() {
  const want = <(int, int), List<String>>{
    (1, 3): ['问谁', '老师', '怎样问才清楚', '读到哪一句', '默读', '不指读'],
    (3, 8): ['预测', '印象', '一件事', '道理'],
    (7, 21): ['阅读链接', '比一比', '积累的词句'],
  };
  want.forEach((k, words) {
    test('第 ${k.$2} 课方法屏讲到课后要求的做法', () {
      final t = _skill(k.$1, k.$2);
      for (final w in words) {
        expect(t, contains(w), reason: '第${k.$2}课：$t');
      }
    });
  });

  test('新要点也进了本课要点清单', () {
    expect((_lesson(3, 8)['keyPoints'] as List).join('|'), contains('印象'));
    expect((_lesson(7, 21)['keyPoints'] as List).join('|'), contains('阅读链接'));
  });
}
