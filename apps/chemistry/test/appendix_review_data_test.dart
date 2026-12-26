import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:lelexue_chemistry/slices/learn/review_appendix_page.dart';
import 'package:lelexue_chemistry/content/appendix_review_loader.dart';

// C-IN-46：附录Ⅰ 仪器图鉴与第 5–7 单元整理与提升复盘数据校验（测试运行目录为 apps/chemistry）。
void main() {
  test('仪器图鉴：id 唯一、字段非空、含教材附录点名的 7 种仪器', () {
    final raw = File('assets/rj/g9a/data/chemistry_appendix_instruments.json')
        .readAsStringSync();
    final list = parseAppendixInstruments(raw);
    expect(list.map((i) => i.id).toSet().length, list.length);
    expect(
      list.map((i) => i.name),
      containsAll(['试管', '烧杯', '量筒', '集气瓶', '滴瓶', '铁架台', '漏斗']),
    );
    for (final i in list) {
      expect(i.use, isNotEmpty);
      expect(i.caution, isNotEmpty);
      expect(i.page, matches(RegExp(r'^P19[01]$')));
    }
  });

  test('整理与提升：第 1–7 单元各 4 个结构节点，页码对应教材', () {
    final raw = File('assets/rj/g9a/data/chemistry_unit_reviews.json')
        .readAsStringSync();
    final list = parseUnitReviews(raw);
    expect(list.map((u) => u.unit).toList(), [1, 2, 3, 4, 5, 6, 7]);
    expect(list.map((u) => u.page).toList(), [
      'P34',
      'P57',
      'P85',
      'P111',
      'P123',
      'P151',
      'P178',
    ]);
    for (final u in list) {
      expect(u.nodes.length, 4);
      for (final n in u.nodes) {
        expect(n.label, isNotEmpty);
        expect(n.summary, isNotEmpty);
      }
    }
  });

  testWidgets('复习与提高页：「查阅」页显示单元复盘与仪器图鉴卡', (tester) async {
    final reviews = parseUnitReviews(
      File('assets/rj/g9a/data/chemistry_unit_reviews.json').readAsStringSync(),
    );
    final ins = parseAppendixInstruments(
      File('assets/rj/g9a/data/chemistry_appendix_instruments.json')
          .readAsStringSync(),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewAppendixPage(reviews: reviews, instruments: ins),
      ),
    );
    expect(find.byKey(const Key('review-game-inst')), findsOneWidget);
    expect(find.byType(LessonPhaseStrip), findsNothing, reason: '复习页不显示学/练/闯栏');
    await tester.tap(find.byKey(const Key('review-tab-ref')));
    await tester.pump();
    expect(find.byType(LessonPhaseStrip), findsNothing);
    expect(find.byKey(const Key('review-unit-1')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('review-unit-7')),
      200,
    );
    expect(find.byKey(const Key('review-unit-7')), findsOneWidget);
    await tester.drag(find.byType(Scrollable), const Offset(0, -120));
    await tester.pump();
    expect(find.text('仪器图鉴'), findsOneWidget);
  });
}
