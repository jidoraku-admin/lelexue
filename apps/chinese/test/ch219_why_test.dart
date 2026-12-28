import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/after_class_items.dart';
import 'package:lelexue_chinese/domain/textbook_point_adapter.dart';
import 'package:lelexue_chinese/ui/sentence_fill_page.dart';

import 'volume_paths.dart';

/// CH-219：课后题要点、语文园地/习作/口语交际的每道选择题都有一句讲解
/// （为什么对、最容易选错的错在哪），答错时显示；没有讲解的题测试报红。
Map<String, dynamic> _read(String name) =>
    jsonDecode(File('$testVolumeDir/$name').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  final items = <Map<String, dynamic>>[];
  for (final l
      in _read('chinese-g3a-after-class-items.json')['lessons'] as List) {
    for (final it in (l as Map)['items'] as List) {
      items.add(it as Map<String, dynamic>);
    }
  }
  for (var u = 1; u <= 8; u++) {
    for (final g in _read('chinese-garden-unit$u.json')['groups'] as List) {
      for (final it in (g as Map)['items'] as List) {
        items.add(it as Map<String, dynamic>);
      }
    }
  }

  test('两份数据共 ${items.length} 道选择题，每题都有讲解，长度合适', () {
    expect(items.length, greaterThanOrEqualTo(268));
    final bad = <String>[];
    for (final it in items) {
      final why = it['why'];
      if (why is! String) {
        bad.add('${it['id']}：没有讲解');
        continue;
      }
      final n = why.runes.length;
      if (n < 12 || n > 60) bad.add('${it['id']}：讲解 $n 字');
      if (!why.endsWith('。')) bad.add('${it['id']}：讲解没有句号结尾');
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('讲解不重复使用同一句（逐题写的，不是套话）', () {
    final seen = <String, String>{};
    for (final it in items) {
      final why = it['why'] as String;
      expect(
        seen.containsKey(why),
        isFalse,
        reason: '${it['id']} 与 ${seen[why]} 讲解相同',
      );
      seen[why] = it['id'] as String;
    }
  });

  test('解析与出题：讲解进入题目', () {
    final lessons = parseAfterClassItems(
      _read('chinese-g3a-after-class-items.json'),
    );
    final cfg = buildTextbookPointChoiceConfig(lessons.first.group, (_) {})!;
    for (final q in cfg.questions) {
      expect(q.explain, isNotNull, reason: q.id);
    }
  });

  testWidgets('答错时显示本题讲解，不再是「想想为什么选它」', (tester) async {
    final lessons = parseAfterClassItems(
      _read('chinese-g3a-after-class-items.json'),
    );
    final cfg = buildTextbookPointChoiceConfig(lessons.first.group, (_) {})!;
    await tester.pumpWidget(MaterialApp(home: SentenceFillPage(config: cfg)));
    final q = cfg.questions.first;
    final wrong = q.options.firstWhere((o) => o.id != q.answer.id);
    await tester.tap(find.byKey(ValueKey('sf-option-${wrong.id}')));
    await tester.pump();
    expect(find.textContaining(q.explain!), findsOneWidget);
    expect(find.textContaining('想想为什么选它'), findsNothing);
  });
}
