import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/textbook_point_items.dart';
import 'package:lelexue_chinese/domain/textbook_point_adapter.dart';

void main() {
  final groups = parseTextbookPointItems(
    jsonDecode(
      File('assets/tongbian/g3a/chinese-g3a-textbook-point-items.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>,
  );

  test('只取 sentence-fill 组，可按单元筛选', () {
    expect(sentenceFillGroups(groups).map((g) => g.id), [
      'similar-chars-u4',
      'synonym-u8',
    ]);
    expect(sentenceFillGroups(groups, unit: 8).map((g) => g.id), [
      'synonym-u8',
    ]);
  });

  test('形近字组：只转带空缺的 6 题，空缺标记规范，答案在候选中', () {
    final g = groups.firstWhere((g) => g.id == 'similar-chars-u4');
    final c = buildTextbookPointFillConfig(g, (_) {})!;
    expect(g.items.length, 7); // 第 7 题是连线题，不转
    expect(c.questions.length, 6);
    for (final q in c.questions) {
      expect(q.sentence, contains('___'));
      expect(q.sentence, isNot(contains('____')));
      expect(q.options.any((o) => o.id == q.answer.id), isTrue);
    }
  });

  test('近义词组是无空缺的判断题，末尾补答案位后能转成练习（走查 B2）', () {
    final g = groups.firstWhere((g) => g.id == 'synonym-u8');
    final cfg = buildTextbookPointFillConfig(g, (_) {});
    expect(cfg, isNotNull);
    expect(cfg!.questions.every((q) => q.sentence.endsWith('___')), isTrue);
  });

  test('CH-213：近义词题每题 3 个像样的选项，答案不全在同一位置', () {
    final g = groups.firstWhere((g) => g.id == 'synonym-u8');
    expect(g.items.length, 5);
    for (final i in g.items) {
      expect(i.options.length, 3, reason: i.id);
      expect(i.options.toSet().length, 3, reason: i.id);
      expect(i.options, contains(i.answer), reason: i.id);
    }
    final cfg = buildTextbookPointFillConfig(g, (_) {})!;
    final pos = {for (final q in cfg.questions) q.options.indexOf(q.answer)};
    expect(pos.length, greaterThan(1));
  });

  test('连线组没有句中选词题，返回 null', () {
    final dict = groups.firstWhere((g) => g.id == 'dict-lookup-u3');
    expect(buildTextbookPointFillConfig(dict, (_) {}), isNull);
  });
}
