import 'support/lamp_texts_fixture.dart';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/choice_level_page.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:material_ui/material_ui.dart';

// PH-112-c：应用关接入测试，覆盖数据加载、判题与页面流程。
// 题目来自 assets/pep/g8a/data/ch01_application.json（决定 0024）。

ChoiceLevel _load() => const ChoiceLevelLoader().parseLevel(
      File('assets/pep/g8a/data/ch01_application.json').readAsStringSync(),
    );

int _wrongIndex(ChoiceQuestion q) => List.generate(q.options.length, (i) => i)
    .firstWhere((i) => i != q.correctIndex);

Future<void> _open(WidgetTester tester, ChoiceLevel level) =>
    tester.pumpWidget(MaterialApp(home: ChoiceLevelPage(lampTexts: testLampTexts, level: level)));

Future<void> _pick(WidgetTester tester, int i) async {
  await tester.tap(find.byKey(Key('choice-option-$i')));
  await tester.pump();
}

void main() {
  test('数据加载：题量满足 1★ 规则，选项不重复，反馈文案非空', () {
    final level = _load();
    expect(level.questions.length, greaterThanOrEqualTo(5));
    expect(level.correctFeedback, isNotEmpty);
    expect(level.wrongFeedback, isNotEmpty);
    for (final q in level.questions) {
      expect(q.options.toSet().length, q.options.length, reason: q.prompt);
      expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
    }
  });

  test('登记表里的应用关文件存在', () {
    final index = const ChoiceLevelLoader()
        .parseIndex(File('assets/pep/g8a/data/levels.json').readAsStringSync());
    final entry = index.firstWhere((e) => e.id == 'ch01-application');
    expect(File(entry.asset).existsSync(), isTrue, reason: entry.asset);
  });

  test('判题：越界下标一律判错', () {
    final q = _load().questions.first;
    expect(q.judge(-1), isFalse);
    expect(q.judge(q.options.length), isFalse);
  });

  testWidgets('页面渲染第一题题干与全部选项', (tester) async {
    final level = _load();
    await _open(tester, level);
    final q = level.questions.first;
    expect(find.textContaining('第 1 / ${level.questions.length} 题'),
        findsOneWidget);
    expect(find.text(q.prompt), findsOneWidget);
    for (var i = 0; i < q.options.length; i++) {
      expect(find.byKey(Key('choice-option-$i')), findsOneWidget);
    }
  });

  testWidgets('全部答对：逐题推进，结算为全对', (tester) async {
    final level = _load();
    final total = level.questions.length;
    await _open(tester, level);
    for (var i = 0; i < total; i++) {
      expect(find.textContaining('第 ${i + 1} / $total 题'), findsOneWidget);
      await _pick(tester, level.questions[i].correctIndex);
      expect(find.text(level.correctFeedback), findsOneWidget);
      await tester.tap(find.text('下一题'));
      await tester.pump();
    }
    expect(find.text('本关结束：答对 $total / $total'), findsOneWidget);
  });

  testWidgets('答错：给出追问反馈，选项锁定后不可改答', (tester) async {
    final level = _load();
    await _open(tester, level);
    final q = level.questions.first;
    await _pick(tester, _wrongIndex(q));
    expect(find.text(level.wrongFeedback), findsOneWidget);
    await _pick(tester, q.correctIndex);
    expect(find.text(level.correctFeedback), findsNothing);
    expect(find.text('我知道了'), findsOneWidget);
  });

  testWidgets('全部答错：结算答对 0 题', (tester) async {
    final level = _load();
    final total = level.questions.length;
    await _open(tester, level);
    for (var i = 0; i < total; i++) {
      await _pick(tester, _wrongIndex(level.questions[i]));
      await tester.tap(find.text('我知道了'));
      await tester.pump();
    }
    expect(find.text('本关结束：答对 0 / $total'), findsOneWidget);
  });
}
