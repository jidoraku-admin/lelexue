import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/ui/unit_explain_page.dart';

void main() {
  test('文字找茬改正选项：不含原错字，含正确字，三个选项互不相同', () {
    final root = jsonDecode(
      File('assets/tongbian/g3a/chinese-g3a-spot-items.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    var n = 0;
    for (final u in root['units'] as List) {
      for (final i in (u as Map)['items'] as List) {
        final text = (i as Map)['text'] as String;
        for (final e in i['errors'] as List) {
          n++;
          final opts = [for (final o in e['options'] as List) '$o'];
          final id = '${i['id']} ${e['wrong']}→${e['right']}';
          expect(opts, contains(e['right']), reason: id);
          expect(opts, isNot(contains(e['wrong'])), reason: '$id 选项里不能出现原错字');
          expect(opts.toSet().length, opts.length, reason: id);
          expect(opts.length, 3, reason: id);
          // 干扰字放进原位置也不能凑成别的正确说法：至少不等于正确字。
          expect(opts.where((o) => o == e['right']).length, 1, reason: id);
          expect(text.contains(e['wrong'] as String), isTrue, reason: id);
        }
      }
    }
    expect(n, 42);
  });

  test('单元讲解页标题栏标题够短（手机上不被省略号截断）', () {
    expect(unitExplainHeaderTitle('第一单元导读'), '导读');
    expect(unitExplainHeaderTitle('第五单元习作单元'), '习作单元');
    expect(unitExplainHeaderTitle('第七单元口语交际习作园地'), '口语习作');
    expect(unitExplainHeaderTitle('第六单元习作园地'), '习作');
    for (final t in ['第一单元园地篇', '第八单元口语交际习作园地']) {
      expect(unitExplainHeaderTitle(t).length, lessThanOrEqualTo(5));
    }
  });
}
