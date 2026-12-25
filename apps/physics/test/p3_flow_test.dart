import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/uniform_motion.dart';
import 'package:lelexue_physics/p3_uniform_page.dart';
import 'package:material_ui/material_ui.dart';
import 'support/settlement_expect.dart';

import 'support/ch01_fixture.dart';

// PH-103-b：P3 数据化后的路程-时间数据判读回归。
// 题目来自 assets/pep/g8a/data/ch01-p3-uniform.json（params 的 intervalS / cumulativeM）。

Future<void> _open(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: P3UniformPage(questions: p3UniformQuestions, source: p3PageSource),
    ),
  );
}

Key _keyFor(MotionKind k) =>
    Key(k == MotionKind.uniform ? 'p3-uniform' : 'p3-variable');

MotionKind _other(MotionKind k) =>
    k == MotionKind.uniform ? MotionKind.variable : MotionKind.uniform;

Future<void> _measureAll(WidgetTester tester) async {
  for (var i = 1; i < 10; i++) {
    final f = find.byKey(Key('p3-seg-$i'));
    if (f.evaluate().isEmpty) break;
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pump();
  }
}

Future<void> _pick(WidgetTester tester, MotionKind k) async {
  await _measureAll(tester);
  await tester.ensureVisible(find.byKey(_keyFor(k)));
  await tester.tap(find.byKey(_keyFor(k)));
  await tester.pump();
}

void main() {
  testWidgets('PH-IN-86：逐题答对、答错的反馈都按本题讲解，变速题不出现匀速结论', (tester) async {
    for (var i = 0; i < p3UniformQuestions.length; i++) {
      final q = p3UniformQuestions[i];
      expect(q.explanation, isNotEmpty);
      for (final right in [true, false]) {
        await tester.pumpWidget(const SizedBox());
        await _open(tester);
        for (var j = 0; j < i; j++) {
          await _pick(tester, p3UniformQuestions[j].answer);
          await tester.ensureVisible(find.byKey(const Key('p3-next')));
          await tester.tap(find.byKey(const Key('p3-next')));
          await tester.pump();
        }
        await _pick(tester, right ? q.answer : _other(q.answer));
        final t = tester.widget<Text>(find.byKey(const Key('p3-feedback'))).data!;
        expect(t, contains(q.explanation), reason: '第 ${i + 1} 题 ${right ? "答对" : "答错"}');
        expect(t.startsWith('回答正确'), right);
        if (q.answer == MotionKind.variable) {
          expect(t, isNot(contains('就是匀速')));
        }
      }
    }
  });

  testWidgets('没量完每一段时，匀速/变速按钮不可点（PH-IN-73）', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('p3-uniform')), warnIfMissed: false);
    await tester.pump();
    expect(find.textContaining('回答正确'), findsNothing);
    await _measureAll(tester);
    expect(find.textContaining('走了'), findsWidgets);
  });

  test('P3 页面文案数据：键齐全，缺键报错', () {
    final d = parseP3PageData(p3PageSource);
    for (final k in p3PageTextKeys) {
      expect(d.text(k), isNotEmpty);
    }
    expect(() => parseP3PageData('{"texts":{}}'), throwsFormatException);
  });

  test('数据化后 P3 题量满足 1★ 规则最低题数，数据点与间隔合法', () {
    expect(p3UniformQuestions.length, greaterThanOrEqualTo(5));
    for (final q in p3UniformQuestions) {
      expect(q.intervalS, greaterThan(0));
      expect(q.cumulativeM.length, greaterThanOrEqualTo(3));
      for (var i = 1; i < q.cumulativeM.length; i++) {
        expect(q.cumulativeM[i], greaterThanOrEqualTo(q.cumulativeM[i - 1]));
      }
    }
  });

  test('题库答案与按数据判定一致，且匀速、变速两类都出现', () {
    final kinds = <MotionKind>{};
    for (final q in p3UniformQuestions) {
      expect(q.answer, classifyMotion(q.cumulativeM));
      expect(q.judge(q.answer), isTrue);
      expect(q.judge(_other(q.answer)), isFalse);
      kinds.add(q.answer);
    }
    expect(kinds, {MotionKind.uniform, MotionKind.variable});
  });

  test('小数数据的累加误差不会把匀速误判为变速', () {
    expect(
      classifyMotion([0, 0.1, 0.2, 0.30000000000000004, 0.4]),
      MotionKind.uniform,
    );
    expect(classifyMotion([0, 0.1, 0.2, 0.35]), MotionKind.variable);
  });

  testWidgets('数据表按 intervalS 与累计路程渲染', (tester) async {
    await _open(tester);
    final q = p3UniformQuestions.first;
    expect(find.text('时间 t / s'), findsOneWidget);
    expect(find.text('路程 s / m'), findsOneWidget);
    expect(find.text('${q.cumulativeM.last.round()}'), findsWidgets);
    expect(
      find.textContaining('第 1 / ${p3UniformQuestions.length} 题'),
      findsOneWidget,
    );
  });

  testWidgets('全部答对：逐题推进，结算满足通关', (tester) async {
    await _open(tester);
    final total = p3UniformQuestions.length;
    for (var i = 0; i < total; i++) {
      expect(find.textContaining('第 ${i + 1} / $total 题'), findsOneWidget);
      await _pick(tester, p3UniformQuestions[i].answer);
      expect(find.textContaining('回答正确'), findsOneWidget);
      // PH-IN-81⑤：最后一题按钮写「完成」，其余写「下一题」；数字无浮点尾巴。
      expect(find.text(i == total - 1 ? '完成' : '下一题'), findsOneWidget);
      expect(find.textContaining(RegExp(r'\d\.\d{4,}')), findsNothing);
      await tester.ensureVisible(find.byKey(const Key('p3-next')));
      await tester.tap(find.byKey(const Key('p3-next')));
      await tester.pump();
    }
    expect(find.textContaining('本关结束：答对 $total / $total'), findsOneWidget);
    expectSettlementShown();
    expect(find.textContaining('已通关'), findsOneWidget);
  });

  testWidgets('答错：给出引导反馈，选项锁定后才可进入下一题', (tester) async {
    await _open(tester);
    await _pick(tester, _other(p3UniformQuestions.first.answer));
    expect(find.textContaining('比较相同时间内走的路程'), findsOneWidget);
    expect(find.textContaining('回答正确'), findsNothing);
    // 已作答后再点另一个选项不改变结果。
    await _pick(tester, p3UniformQuestions.first.answer);
    expect(find.textContaining('回答正确'), findsNothing);
    expect(find.text('下一题'), findsOneWidget);
  });

  testWidgets('全部答错：未通关', (tester) async {
    await _open(tester);
    final total = p3UniformQuestions.length;
    for (var i = 0; i < total; i++) {
      await _pick(tester, _other(p3UniformQuestions[i].answer));
      await tester.ensureVisible(find.byKey(const Key('p3-next')));
      await tester.tap(find.byKey(const Key('p3-next')));
      await tester.pump();
    }
    expect(find.textContaining('本关结束：答对 0 / $total'), findsOneWidget);
    expect(find.textContaining('未通关'), findsOneWidget);
  });
}
