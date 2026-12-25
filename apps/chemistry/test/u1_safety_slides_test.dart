import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/slices/u1_safety/safety_slides.dart';
import 'package:lelexue_chemistry/slices/u1_safety/u1_safety_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

// 安全讲解：逐张看（一次一张、下一张固定在底部）、每张有画、小测后进结算页。
void main() {
  Future<void> open(WidgetTester t) async {
    t.view.physicalSize = const Size(390, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: U1SafetyPage()));
    await t.pump();
  }

  test('数据：每张都有规则、原因、判断句；措辞不鼓励在家做', () {
    expect(safetySlides.length, greaterThanOrEqualTo(7));
    expect(safetySlides.map((s) => s.id).toSet().length, safetySlides.length);
    for (final s in safetySlides) {
      expect(s.rule, isNotEmpty);
      expect(s.why, isNotEmpty);
      expect(s.quiz, isNotEmpty);
      expect(s.rule + s.why, isNot(contains('在家做')));
    }
    expect(safetySlides.any((s) => s.quizOk), isTrue);
    expect(safetySlides.any((s) => !s.quizOk), isTrue);
  });

  testWidgets('一次只显示一张，有画，下一张按钮始终在屏内', (t) async {
    await open(t);
    for (var i = 0; i < safetySlides.length; i++) {
      expect(find.byKey(Key('safety-slide-$i')), findsOneWidget);
      expect(
        find.byKey(Key('safety-art-${safetySlides[i].id}')),
        findsOneWidget,
      );
      expect(find.byType(CustomPaint), findsWidgets);
      expect(find.byKey(const Key('safety-dots')), findsOneWidget);
      // 其它张不同时出现
      expect(find.byKey(Key('safety-slide-${i + 1}')), findsNothing);
      final r = t.getRect(find.byKey(const Key('safety-next')));
      expect(r.bottom, lessThanOrEqualTo(800));
      expect(find.text('仅作教材实验示意：只在老师指导下做实验，不要在家自己尝试。'), findsOneWidget);
      await t.tap(find.byKey(const Key('safety-next')));
      await t.pump();
    }
    expect(find.byKey(const Key('safety-quiz-0')), findsOneWidget);
  });

  testWidgets('上一张可回退', (t) async {
    await open(t);
    expect(find.byKey(const Key('safety-prev')), findsNothing);
    await t.tap(find.byKey(const Key('safety-next')));
    await t.pump();
    await t.tap(find.byKey(const Key('safety-prev')));
    await t.pump();
    expect(find.byKey(const Key('safety-slide-0')), findsOneWidget);
  });

  testWidgets('全对走到结算页并出 golden', (t) async {
    await open(t);
    for (var i = 0; i < safetySlides.length; i++) {
      await t.tap(find.byKey(const Key('safety-next')));
      await t.pump();
    }
    for (final s in safetySlides) {
      await t.tap(find.text(s.quizOk ? '应该这样做' : '不能这样做'));
      await t.pump();
      expect(find.byKey(const Key('safety-quiz-result')), findsOneWidget);
      await t.tap(find.byKey(const Key('safety-quiz-next')));
      await t.pump();
    }
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.byType(SettlementPanel), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/safety_settlement.png'),
    );
  });

  testWidgets('答错题给出规则复述，星级随首次答对下降', (t) async {
    await open(t);
    for (var i = 0; i < safetySlides.length; i++) {
      await t.tap(find.byKey(const Key('safety-next')));
      await t.pump();
    }
    for (final s in safetySlides) {
      await t.tap(find.text(s.quizOk ? '不能这样做' : '应该这样做'));
      await t.pump();
      expect(find.textContaining('再记一记'), findsOneWidget);
      await t.tap(find.byKey(const Key('safety-quiz-next')));
      await t.pump();
    }
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.textContaining('一次答对 0 /'), findsOneWidget);
  });

  testWidgets('八张示意画总览 golden', (t) async {
    t.view.physicalSize = const Size(900, 1300);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GridView.count(
            crossAxisCount: 2,
            childAspectRatio: 4 / 3,
            padding: const EdgeInsets.all(8),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: [
              for (final s in safetySlides)
                CustomPaint(painter: SafetyScenePainter(s.id)),
            ],
          ),
        ),
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/safety_scenes_sheet.png'),
    );
  });
}
