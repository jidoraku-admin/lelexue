// MA-91：学页检查题选项洗牌并重映射 answer。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';

void main() {
  test('洗牌保持答案内容不变，且同题结果确定', () {
    final a = shuffleCheckOptions('题干甲', ['对', '错1', '错2', '错3'], 0);
    final b = shuffleCheckOptions('题干甲', ['对', '错1', '错2', '错3'], 0);
    expect(a.options, b.options);
    expect(a.options[a.answer], '对');
    expect(a.options.toSet(), {'对', '错1', '错2', '错3'});
  });

  test('不同题干答案位置分散，越界答案原样返回', () {
    final pos = <int>{
      for (var i = 0; i < 40; i++)
        shuffleCheckOptions('题$i', ['对', 'x', 'y'], 0).answer,
    };
    expect(pos.length, greaterThan(1));
    final r = shuffleCheckOptions('s', ['a', 'b'], 5);
    expect(r.options, ['a', 'b']);
    expect(r.answer, 5);
  });

  test('真实学页数据：洗牌后任一答案位置占比不超 50%（决定 0087）', () {
    final dir = Directory('assets/pep/g3a/learn');
    final count = <int, int>{};
    var total = 0;
    for (final f in dir.listSync().whereType<File>()) {
      if (!RegExp(r'unit\d+\.json$').hasMatch(f.path)) continue;
      final m = jsonDecode(f.readAsStringSync()) as Map;
      for (final l in m['lessons'] as List) {
        for (final s in (l as Map)['screens'] as List) {
          final c = (s as Map)['check'];
          if (c is! Map) continue;
          final opts = [for (final o in c['options'] as List) '$o'];
          final ans = c['answer'] as int;
          final r = shuffleCheckOptions('${c['stem']}', opts, ans);
          expect(r.options[r.answer], opts[ans]);
          count[r.answer] = (count[r.answer] ?? 0) + 1;
          total++;
        }
      }
    }
    expect(total, greaterThan(0));
    for (final e in count.entries) {
      expect(e.value / total, lessThanOrEqualTo(0.5), reason: '位置 ${e.key}');
    }
  });
}
