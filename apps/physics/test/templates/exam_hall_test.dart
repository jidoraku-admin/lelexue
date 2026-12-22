import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/templates/exam_hall/exam_hall_page.dart';
import 'package:lelexue_physics/templates/exam_hall/exam_logic.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39：R11 书院考场。
void main() {
  const dir = 'assets/pep/g8a/data';
  final src = File('$dir/exam_hall.json').readAsStringSync();
  final data = parseExamData(src);

  ExamQuestion q(String p, [int correct = 0]) => ExamQuestion(
    prompt: 'q',
    pointId: p,
    options: const ['a', 'b'],
    correctIndex: correct,
    explanation: 'e',
  );

  test('judgeExam 在门槛 ±1', () {
    List<bool> n(int hits) => [for (var i = 0; i < 8; i++) i < hits];
    expect(judgeExam(n(5), passDamage: 6).passed, isFalse);
    expect(judgeExam(n(6), passDamage: 6).passed, isTrue);
    expect(judgeExam(n(7), passDamage: 6).passed, isTrue);
    expect(judgeExam(n(6), passDamage: 6).hits, 6);
  });

  test('weakPoints 只返回错题知识点且去重', () {
    final qs = [q('k1'), q('k2'), q('k1'), q('k3')];
    expect(weakPoints(qs, [false, true, false, false]), ['k1', 'k3']);
    expect(weakPoints(qs, [true, true, true, true]), isEmpty);
  });

  test('键齐全，缺键抛 FormatException', () {
    expect(data.texts.keys, containsAll(examTextKeys));
    final bad = jsonDecode(src) as Map<String, dynamic>;
    (bad['texts'] as Map).remove('passed');
    expect(() => parseExamData(jsonEncode(bad)), throwsFormatException);
  });

  test('六章数据：passDamage<=hp，题库够 hp 题且 8–14 题、同知识点连续≤3', () {
    expect(data.chapters.map((c) => c.chapter), [1, 2, 3, 4, 5, 6]);
    for (final c in data.chapters) {
      expect(c.passDamage <= c.hp, isTrue, reason: '第${c.chapter}章');
      expect(c.hp, inInclusiveRange(8, 14));
      final bank = jsonDecode(File('$dir/${c.bossBank}').readAsStringSync());
      final qs = parseExamQuestions(bank, c.hp);
      expect(qs.length, c.hp);
      var run = 1;
      for (var i = 1; i < qs.length; i++) {
        run = qs[i].pointId == qs[i - 1].pointId ? run + 1 : 1;
        expect(run <= 3, isTrue, reason: '第${c.chapter}章第$i题');
      }
      expect(File('$dir/${c.reviewBank}').existsSync(), isTrue);
    }
  });

  test('pointOrdinal', () {
    expect(pointOrdinal('physics.g8.v1.u01.k003'), 3);
    expect(pointOrdinal('x'), 0);
  });

  Widget host(
    int ch,
    VoidCallback onPassed, {
    void Function(String)? onReview,
  }) => MaterialApp(
    home: ExamHallPage(
      chapter: ch,
      onPassed: onPassed,
      source: src,
      bankSource: File('$dir/ch0$ch-boss.json').readAsStringSync(),
      onReview: onReview,
    ),
  );

  void tall(WidgetTester t) {
    t.view.physicalSize = const Size(800, 4000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  Future<void> answerAll(
    WidgetTester t,
    int ch, {
    required int wrongFirst,
  }) async {
    final c = data.chapter(ch);
    final bank = jsonDecode(File('$dir/ch0$ch-boss.json').readAsStringSync());
    final qs = parseExamQuestions(bank, c.hp);
    for (var i = 0; i < qs.length; i++) {
      final right = qs[i].correctIndex;
      final pick = i < wrongFirst ? (right + 1) % qs[i].options.length : right;
      await t.tap(find.byKey(Key('exam-option-$pick')));
      await t.pump();
      await t.tap(find.byKey(const Key('exam-next')));
      await t.pump();
    }
  }

  testWidgets('全对：通过一次回调，无温习链接', (t) async {
    tall(t);
    var passed = 0;
    await t.pumpWidget(host(1, () => passed++));
    await t.pumpAndSettle();
    await answerAll(t, 1, wrongFirst: 0);
    expect(passed, 1);
    expect(find.byKey(const Key('exam-result')), findsOneWidget);
    expect(find.byKey(const Key('exam-close')), findsOneWidget);
  });

  testWidgets('失败：不回调，结果页有温习键，可再来一次', (t) async {
    tall(t);
    var passed = 0;
    String? reviewed;
    await t.pumpWidget(host(1, () => passed++, onReview: (p) => reviewed = p));
    await t.pumpAndSettle();
    await answerAll(t, 1, wrongFirst: 3);
    expect(passed, 0);
    final weak = find.byWidgetPredicate(
      (w) => w.key is Key && '${w.key}'.contains('exam-weak-'),
    );
    expect(weak, findsWidgets);
    await t.tap(weak.first);
    expect(reviewed, isNotNull);
    expect(find.textContaining('再来一次'), findsWidgets);
    expect(find.textContaining('失败'), findsNothing);
    await t.tap(find.byKey(const Key('exam-retry')));
    await t.pump();
    expect(find.byKey(const Key('exam-prompt')), findsOneWidget);
  });

  testWidgets('无计时：pump 60 秒后状态不变', (t) async {
    tall(t);
    await t.pumpWidget(host(2, () {}));
    await t.pumpAndSettle();
    final before =
        (t.widget(find.byKey(const Key('exam-progress'))) as Text).data;
    await t.pump(const Duration(seconds: 60));
    expect(
      (t.widget(find.byKey(const Key('exam-progress'))) as Text).data,
      before,
    );
  });
}
