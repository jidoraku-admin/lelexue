import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/triple_match_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/triple_match/triple_match_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart';

List<TripleLevel> _levels() => parseTripleLevels(
  File('assets/rj/g9a/data/chemistry_triple_match.json').readAsStringSync(),
);

Future<void> _tap(WidgetTester t, String id) async {
  await t.ensureVisible(find.byKey(Key('tm-card-$id')));
  await t.tap(find.byKey(Key('tm-card-$id')));
  await t.pump();
}

void main() {
  test('数据：第一关 3 组 9 张，每组名称、符号、图各一张', () {
    final lv = _levels();
    expect(lv.length, greaterThanOrEqualTo(3));
    expect(lv.first.groups.length, 3);
    expect(lv.first.cards.length, 9);
    for (final l in lv) {
      expect({for (final g in l.groups) g.symbol}.length, l.groups.length);
    }
  });

  test('判定：同组消除；跨组与两同一异给出原因', () {
    final l = _levels().first;
    final c = {for (final x in l.cards) x.id: x};
    expect(
      judgeTriple(l, [c['h-name']!, c['h-symbol']!, c['h-picture']!]).cleared,
      isTrue,
    );
    final two = judgeTriple(l, [c['h-name']!, c['h-symbol']!, c['o-picture']!]);
    expect(two.cleared, isFalse);
    expect(two.wrongNote, contains('氧'));
    expect(
      judgeTriple(l, [c['h-name']!, c['o-symbol']!, c['c-picture']!]).cleared,
      isFalse,
    );
  });

  test('数据校验：缺字段报错', () {
    expect(() => parseTripleLevels('{"levels": []}'), throwsFormatException);
    expect(() => parseTripleLevels('{"x":1}'), throwsFormatException);
  });

  testWidgets('页面：错三张弹回并提示，对三张消除，消完显示结算', (t) async {
    final s = ChemistryScoring(userId: UserId('u'));
    final l = _levels().first;
    await t.pumpWidget(
      MaterialApp(
        home: TripleMatchPage(scoring: s, level: l),
      ),
    );
    expect(find.byKey(const Key('tm-finger')), findsOneWidget);
    await _tap(t, 'h-name');
    await _tap(t, 'h-symbol');
    await _tap(t, 'o-picture');
    expect(find.byKey(const Key('tm-note')), findsOneWidget);
    expect(find.text('已消 0/3 组'), findsOneWidget);
    expect(find.byKey(const Key('tm-card-h-name')), findsOneWidget);
    for (final g in ['h', 'o', 'c']) {
      for (final k in ['name', 'symbol', 'picture']) {
        await _tap(t, '$g-$k');
      }
    }
    // 走到结算页：乐乐、星级、下一步；错一次只记一组（h），首次正确 2/3，不会因一次错得 0 星。
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.text('完成，回到课'), findsOneWidget);
    expect(find.textContaining('一次答对 2 /'), findsOneWidget);
    expect(find.byKey(const Key('tm-card-h-name')), findsNothing);
    // 决定 0094：三连消结算页 golden 图。
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/triple_match_settlement.png'),
    );
  });

  testWidgets('页面：再点已选的卡可放回', (t) async {
    final l = _levels().first;
    await t.pumpWidget(
      MaterialApp(
        home: TripleMatchPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          level: l,
        ),
      ),
    );
    await _tap(t, 'h-name');
    await _tap(t, 'h-name');
    await _tap(t, 'h-symbol');
    await _tap(t, 'h-picture');
    expect(find.byKey(const Key('tm-note')), findsNothing);
    await _tap(t, 'h-name');
    expect(find.byKey(const Key('tm-reason')), findsOneWidget);
  });
}
