import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/appendix_review_loader.dart';
import 'package:lelexue_chemistry/slices/lab_art/lab_art.dart';
import 'package:lelexue_chemistry/slices/learn/review_appendix_page.dart';
import 'package:lelexue_chemistry/slices/learn/review_games.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

// 复习与提高：仪器点名配图、单元配对、单元快速分类三个小游戏，都会走到结算页。
final _reviews = parseUnitReviews(
  File('assets/rj/g9a/data/chemistry_unit_reviews.json').readAsStringSync(),
);
final _ins = parseAppendixInstruments(
  File('assets/rj/g9a/data/chemistry_appendix_instruments.json')
      .readAsStringSync(),
);

Future<void> _open(WidgetTester t) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: ReviewAppendixPage(reviews: _reviews, instruments: _ins),
    ),
  );
  await t.pump();
}

Future<void> _tab(WidgetTester t, String k) async {
  await t.tap(find.byKey(Key('review-tab-$k')));
  await t.pump();
}

void main() {
  test('数据：仪器含试管、烧杯、集气瓶、漏斗，且都有画', () {
    final names = _ins.map((i) => i.name);
    expect(names, containsAll(['试管', '烧杯', '集气瓶', '漏斗']));
    for (final i in _ins) {
      expect(instrumentArt.containsKey(i.id), isTrue, reason: '${i.name} 缺画');
    }
  });

  test('出题：每题 4 张图、含正确项、无重复，正确位置有变化', () {
    final qs = buildInstrumentQuestions(_ins);
    expect(qs.length, _ins.length);
    final slots = <int>{};
    for (final q in qs) {
      expect(q.options.length, 4);
      expect(q.options.map((o) => o.id).toSet().length, 4);
      final at = q.options.indexWhere((o) => o.id == q.target.id);
      expect(at, isNot(-1));
      slots.add(at);
    }
    expect(slots.length, greaterThan(1));
    expect(qs.any((q) => q.byName) && qs.any((q) => !q.byName), isTrue);
  });

  test('配对右栏顺序不与左栏同序且是排列', () {
    for (final n in [2, 3, 4, 5, 6]) {
      final o = pairOrder(n);
      expect(o.toSet().length, n);
      expect(List.generate(n, (i) => i), isNot(o));
    }
  });

  test('分类卡：每单元一张，候选含正确项且不重复', () {
    final cs = buildSortCards(_reviews);
    expect(cs.map((c) => c.unit.unit).toSet().length, _reviews.length);
    for (final c in cs) {
      expect(c.options.length, 3);
      expect(c.options.map((o) => o.unit).toSet().length, 3);
      expect(c.options.any((o) => o.unit == c.unit.unit), isTrue);
    }
  });

  testWidgets('每件仪器的画都能画出来（总览 golden）', (t) async {
    t.view.physicalSize = const Size(700, 560);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final k in LabInstrument.values)
                Container(
                  color: Colors.white,
                  child: InstrumentArt(
                    k,
                    size: 150,
                    flame: k == LabInstrument.lamp,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/instrument_art_sheet.png'),
    );
  });

  testWidgets('仪器点名：全对走到结算页', (t) async {
    await _open(t);
    final qs = buildInstrumentQuestions(_ins);
    expect(find.byKey(const Key('inst-q-0')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/review_instrument_question.png'),
    );
    for (var i = 0; i < qs.length; i++) {
      expect(find.byKey(Key('inst-q-$i')), findsOneWidget);
      await t.tap(find.byKey(Key('inst-opt-${qs[i].target.id}')));
      await t.pump();
      expect(find.byKey(const Key('inst-result')), findsOneWidget);
      await t.tap(find.byKey(const Key('inst-next')));
      await t.pump();
    }
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    expect(t.widget<LxStars>(find.byType(LxStars)).count, 3);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/review_instrument_settlement.png'),
    );
  });

  testWidgets('仪器点名：全选错只给 0 星，也能走完', (t) async {
    await _open(t);
    final qs = buildInstrumentQuestions(_ins);
    for (final q in qs) {
      final wrong = q.options.firstWhere((o) => o.id != q.target.id);
      await t.tap(find.byKey(Key('inst-opt-${wrong.id}')));
      await t.pump();
      expect(find.textContaining('这是${q.target.name}'), findsOneWidget);
      await t.tap(find.byKey(const Key('inst-next')));
      await t.pump();
    }
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(t.widget<LxStars>(find.byType(LxStars)).count, 0);
  });

  testWidgets('单元配对：选一单元配完走到结算页；配错记一次', (t) async {
    await _open(t);
    await _tab(t, 'pair');
    final u = _reviews.first;
    // 先配错一次：第 0 个知识点点到第 1 个说明
    await t.tap(find.byKey(const Key('pair-left-0')));
    await t.pump();
    await t.tap(find.byKey(const Key('pair-right-1')));
    await t.pump();
    expect(find.textContaining('不是这一条'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/review_pair.png'),
    );
    for (var i = 0; i < u.nodes.length; i++) {
      await t.tap(find.byKey(Key('pair-left-$i')));
      await t.pump();
      await t.tap(find.byKey(Key('pair-right-$i')));
      await t.pump();
    }
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    // 4 个里错了 1 个：一次答对 3 / 4，两星
    expect(find.textContaining('一次答对 3 / 4 题'), findsOneWidget);
    expect(t.widget<LxStars>(find.byType(LxStars)).count, 2);
    // 换到第 7 单元重新开局
    await t.tap(find.byKey(const Key('pair-unit-7')));
    await t.pump();
    expect(find.byKey(const Key('chem-settlement')), findsNothing);
    expect(find.textContaining('能源的合理利用与开发'), findsOneWidget);
  });

  testWidgets('单元快速分类：全对走到结算页', (t) async {
    await _open(t);
    await _tab(t, 'sort');
    final cards = buildSortCards(_reviews);
    for (var i = 0; i < cards.length; i++) {
      expect(find.byKey(Key('sort-q-$i')), findsOneWidget);
      await t.tap(find.byKey(Key('sort-opt-${cards[i].unit.unit}')));
      await t.pump();
      expect(find.byKey(const Key('sort-result')), findsOneWidget);
      await t.tap(find.byKey(const Key('sort-next')));
      await t.pump();
    }
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(t.widget<LxStars>(find.byType(LxStars)).count, 3);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/review_sort_settlement.png'),
    );
  });

  testWidgets('查阅页仍保留单元复盘与仪器图鉴文字', (t) async {
    await _open(t);
    await _tab(t, 'ref');
    expect(find.byKey(const Key('review-unit-1')), findsOneWidget);
    await t.scrollUntilVisible(find.text('仪器图鉴'), 300);
    expect(find.text('仪器图鉴'), findsOneWidget);
  });

  testWidgets('选中的页签是绿底白字，其余页签深色字', (t) async {
    await _open(t);
    TextStyle? styleOf(String k, String label) => t
        .widget<Text>(
          find.descendant(
            of: find.byKey(Key('review-tab-$k')),
            matching: find.text(label),
          ),
        )
        .style;
    expect(styleOf('inst', '仪器点名')!.color, Colors.white);
    expect(styleOf('pair', '单元配对')!.color, isNot(Colors.white));
    await _tab(t, 'pair');
    expect(styleOf('pair', '单元配对')!.color, Colors.white);
    expect(styleOf('inst', '仪器点名')!.color, isNot(Colors.white));
  });
}
