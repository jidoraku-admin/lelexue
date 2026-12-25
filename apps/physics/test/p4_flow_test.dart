import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/p4_frame_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/settlement_expect.dart';

import 'support/ch01_fixture.dart';

// PH-104-b：P4 场景选择数据化后的回归。
// 题目来自 assets/pep/g8a/data/ch01-p4-frame.json。

Future<void> _open(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: P4FramePage(questions: p4FrameQuestions, source: p4PageSource),
    ),
  );
}

int _wrongIndex(FrameQuestion q) => List.generate(
  q.options.length,
  (i) => i,
).firstWhere((i) => i != q.correctIndex);

Future<void> _pick(WidgetTester tester, int i) async {
  await tester.tap(find.byKey(Key('p4-option-$i')));
  await tester.pump();
}

void main() {
  test('P4 页面文案数据：键齐全，缺键报错', () {
    final d = parseP4PageData(p4PageSource);
    for (final k in p4PageTextKeys) {
      expect(d.text(k), isNotEmpty);
    }
    expect(() => parseP4PageData('{"texts":{}}'), throwsFormatException);
  });

  test('数据化后 P4 题量满足 1★ 规则最低题数，选项与答案索引合法', () {
    expect(p4FrameQuestions.length, greaterThanOrEqualTo(5));
    for (final q in p4FrameQuestions) {
      expect(q.prompt, isNotEmpty);
      expect(q.options.length, greaterThanOrEqualTo(2));
      expect(q.options.toSet().length, q.options.length, reason: '选项不重复');
      expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
    }
  });

  test('判题：仅正确索引为真', () {
    for (final q in p4FrameQuestions) {
      for (var i = 0; i < q.options.length; i++) {
        expect(q.judge(i), i == q.correctIndex);
      }
    }
  });

  testWidgets('页面按题库渲染题干与全部选项', (tester) async {
    await _open(tester);
    final q = p4FrameQuestions.first;
    expect(
      find.textContaining('第 1 / ${p4FrameQuestions.length} 题'),
      findsOneWidget,
    );
    expect(find.text(q.prompt), findsOneWidget);
    for (var i = 0; i < q.options.length; i++) {
      expect(find.byKey(Key('p4-option-$i')), findsOneWidget);
    }
  });

  testWidgets('全部答对：逐题推进，结算满足通关', (tester) async {
    await _open(tester);
    final total = p4FrameQuestions.length;
    for (var i = 0; i < total; i++) {
      expect(find.textContaining('第 ${i + 1} / $total 题'), findsOneWidget);
      await _pick(tester, p4FrameQuestions[i].correctIndex);
      expect(find.textContaining('回答正确'), findsOneWidget);
      await tester.tap(
        find.text('下一题').evaluate().isNotEmpty
            ? find.text('下一题')
            : find.text('完成'),
      );
      await tester.pump();
    }
    expect(find.textContaining('本关结束：答对 $total / $total'), findsOneWidget);
    expectSettlementShown();
    expect(find.textContaining('已通关'), findsOneWidget);
  });

  testWidgets('答错：给出引导反馈，选项锁定后不可改答', (tester) async {
    await _open(tester);
    final q = p4FrameQuestions.first;
    await _pick(tester, _wrongIndex(q));
    expect(find.textContaining('位置有没有变化'), findsOneWidget);
    await _pick(tester, q.correctIndex);
    expect(find.textContaining('回答正确'), findsNothing);
    expect(find.text('下一题'), findsOneWidget);
  });

  testWidgets('全部答错：未通关', (tester) async {
    await _open(tester);
    final total = p4FrameQuestions.length;
    for (var i = 0; i < total; i++) {
      await _pick(tester, _wrongIndex(p4FrameQuestions[i]));
      await tester.tap(
        find.text('下一题').evaluate().isNotEmpty
            ? find.text('下一题')
            : find.text('完成'),
      );
      await tester.pump();
    }
    expect(find.textContaining('本关结束：答对 0 / $total'), findsOneWidget);
    expect(find.textContaining('未通关'), findsOneWidget);
  });
}
