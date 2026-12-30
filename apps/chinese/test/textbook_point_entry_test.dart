import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/textbook_point_items.dart';
import 'package:lelexue_chinese/domain/textbook_point_adapter.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';

import 'toc_fixture.dart';
import 'volume_paths.dart';

// CH-96：单元页的教材点专练入口（形近字对比在第 4 单元，近义词替换在第 8 单元）。

Widget _app() => MaterialApp(
  home: ChineseEntry(
    tocLoader: testTocLoader,
    userId: UserId('u-point'),
    onExit: () {},
    loader: () async => ChineseUnitData.fromJson(
      jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
          as Map<String, dynamic>,
    ),
    onAnswer: (_) {},
    storyLoader: (_) async => throw UnimplementedError(),
    unlockAll: true,
  ),
);

void main() {
  testWidgets('第 1 单元没有教材点专练；第 4 单元出现形近字入口并可打开', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('minor-notice-dismiss')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('point-similar-chars-u4')), findsNothing);
    await t.tap(find.byKey(const ValueKey('unit-4')));
    await t.pumpAndSettle();
    // 教材点题目经 rootBundle 真实 IO 异步加载，不受 fake async 控制；等一下再刷新。
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await t.pumpAndSettle();
    final entry = find.byKey(const ValueKey('point-similar-chars-u4'));
    expect(entry, findsOneWidget);
    expect(find.byKey(const ValueKey('point-polyphone-u4')), findsOneWidget);
    // 手机宽度下按钮标题放不下长点名：按钮只写「教材点专练」，点名在上方可换行，分得清是哪一项。
    expect(find.text('教材点专练'), findsWidgets);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('point-polyphone-u4')).hitTestable(),
        matching: find.textContaining('：'),
      ),
      findsNothing,
    );
    await t.tap(entry);
    await t.pumpAndSettle();
    expect(find.textContaining('教材点专练'), findsWidgets);
  });

  test('查字典组：选择题转句中选词，连线题转配对；多音字组没有连线', () {
    final data = jsonDecode(
      File('$testVolumeDir/chinese-g3a-textbook-point-items.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    final groups = parseTextbookPointItems(data);
    final dict = pinyinGroups(
      groups,
      unit: 3,
    ).firstWhere((g) => g.id == 'dict-lookup-u3');
    final fill = buildTextbookPointChoiceConfig(dict, (_) {})!;
    expect(fill.questions.length, 4);
    expect(fill.questions.first.sentence, contains('___'));
    final match = buildTextbookPointMatchConfig(dict, (_) {})!;
    expect(match.pairs.length, 6);
    final poly = pinyinGroups(
      groups,
      unit: 4,
    ).firstWhere((g) => g.id == 'polyphone-u4');
    expect(buildTextbookPointMatchConfig(poly, (_) {}), isNull);
    expect(buildTextbookPointChoiceConfig(poly, (_) {})!.questions.length, 6);
  });

  test('CH-112：选项按题 id 固定洗牌，答案仍在选项中且不恒在第 1 项', () {
    final data = jsonDecode(
      File('$testVolumeDir/chinese-g3a-textbook-point-items.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    final groups = parseTextbookPointItems(data);
    var notFirst = 0;
    var total = 0;
    for (final g in pinyinGroups(groups)) {
      final a = buildTextbookPointChoiceConfig(g, (_) {});
      final b = buildTextbookPointChoiceConfig(g, (_) {});
      if (a == null || b == null) continue;
      for (var k = 0; k < a.questions.length; k++) {
        final q = a.questions[k];
        expect(q.options.map((o) => o.prompt), contains(q.answer.prompt));
        expect(
          q.options.map((o) => o.id).toList(),
          b.questions[k].options.map((o) => o.id).toList(),
        );
        total++;
        if (q.options.first.id != q.answer.id) notFirst++;
      }
    }
    expect(total, greaterThan(0));
    expect(notFirst, greaterThan(0));
  });

  test('CH-112：教材点选择题答案位置分布，任一位置占比不超过 50%', () {
    final data = jsonDecode(
      File('$testVolumeDir/chinese-g3a-textbook-point-items.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    final counts = <int, int>{};
    var total = 0;
    for (final g in parseTextbookPointItems(data)) {
      final c = buildTextbookPointChoiceConfig(g, (_) {});
      if (c == null) continue;
      for (final q in c.questions) {
        final pos = q.options.indexWhere((o) => o.id == q.answer.id);
        expect(pos, greaterThanOrEqualTo(0));
        counts[pos] = (counts[pos] ?? 0) + 1;
        total++;
      }
    }
    expect(total, greaterThan(0));
    for (final e in counts.entries) {
      expect(e.value / total, lessThanOrEqualTo(0.5), reason: '位置 ${e.key}');
    }
  });
}
