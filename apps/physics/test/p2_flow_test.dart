import 'package:flutter_test/flutter_test.dart';
import 'support/p2_measure.dart';
import 'package:lelexue_physics/core/speed_answer.dart';
import 'package:lelexue_physics/p2_speed_page.dart';
import 'package:material_ui/material_ui.dart';
import 'support/settlement_expect.dart';

import 'support/ch01_fixture.dart';

// PH-102-b：P2 数据化后的单位与误差判定回归。
// 题目来自 assets/pep/g8a/data/ch01-p2-speed.json（params 的 distanceM / timeS）。

String _fmt(double v) => v.toStringAsPrecision(6);

Future<void> _open(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: P2SpeedPage(questions: p2SpeedQuestions, texts: ch01.p2Texts),
    ),
  );
}

Future<void> _submit(WidgetTester tester, String text) async {
  await measureP2(tester);
  await tester.pump();
  await tester.enterText(find.byKey(const Key('p2-answer')), text);
  await tester.tap(find.text('确认'));
  await tester.pump();
}

void main() {
  testWidgets('PH-IN-73：P2 先量路程、读秒表，数据齐了才能确认', (tester) async {
    await _open(tester);
    await tester.enterText(find.byKey(const Key('p2-answer')), '0.5 m/s');
    await tester.tap(find.text('确认'), warnIfMissed: false);
    await tester.pump();
    expect(find.textContaining('回答正确'), findsNothing);
    // 标记没对准终点线：不给记下路程。
    await tester.ensureVisible(find.byKey(const Key('p2-measure-dist')));
    await tester.tap(find.byKey(const Key('p2-measure-dist')));
    await tester.pump();
    expect(find.textContaining('还没到终点线'), findsOneWidget);
    expect(find.textContaining('路程 s ='), findsNothing);
    await measureP2(tester);
    expect(find.textContaining('路程 s ='), findsOneWidget);
    expect(find.byKey(const Key('p2-time-chip')), findsOneWidget);
    await tester.tap(find.text('确认'));
    await tester.pump();
    expect(find.textContaining('回答正确'), findsOneWidget);
  });

  test('PH-IN-24：P2 页面文案全部来自题库数据，键齐全且无多余空值', () {
    const keys = [
      'title',
      'conceptK2',
      'conceptK4',
      'conceptK6',
      'progress',
      'answerLabel',
      'answerHint',
      'feedbackCorrect',
      'feedbackWrongValue',
      'feedbackWrongUnit',
      'feedbackMissingUnit',
      'feedbackUnparsable',
      'next',
      'confirm',
      'summary',
      'passed',
      'failed',
      'back',
      'measureHint',
      'measureDone',
      'measureDistBtn',
      'measureTimeBtn',
      'measureDist',
      'measureTime',
    ];
    for (final k in keys) {
      expect(ch01.p2Texts[k] ?? '', isNotEmpty, reason: k);
    }
  });

  test('数据化后 P2 题量满足 1★ 规则最低题数，且每题有正的路程与时间', () {
    expect(p2SpeedQuestions.length, greaterThanOrEqualTo(5));
    for (final q in p2SpeedQuestions) {
      expect(q.distanceM, greaterThan(0));
      expect(q.timeS, greaterThan(0));
    }
  });

  test('每题：m/s、km/h 写法与误差边界判定一致', () {
    for (final q in p2SpeedQuestions) {
      final v = q.trueSpeedMps;
      expect(q.judge('${_fmt(v)} m/s'), SpeedJudgement.correct);
      expect(q.judge('${_fmt(v * 3.6)} km/h'), SpeedJudgement.correct);
      expect(q.judge('${_fmt(v * 1.019)} m/s'), SpeedJudgement.correct);
      expect(q.judge('${_fmt(v * 0.981)} m/s'), SpeedJudgement.correct);
      expect(q.judge('${_fmt(v * 1.03)} m/s'), SpeedJudgement.wrongValue);
      expect(q.judge('${_fmt(v * 0.97)} m/s'), SpeedJudgement.wrongValue);
      // 数值对、单位换错（把 m/s 的数当 km/h）。
      expect(q.judge('${_fmt(v)} km/h'), SpeedJudgement.wrongValue);
      expect(q.judge('${_fmt(v)} m'), SpeedJudgement.wrongUnit);
      expect(q.judge(_fmt(v)), SpeedJudgement.missingUnit);
      // t / s 颠倒必须判错（与真值差距大于误差时才有意义）。
      final inverted = q.timeS / q.distanceM;
      if ((inverted - v).abs() > v * 0.03) {
        expect(q.judge('${_fmt(inverted)} m/s'), SpeedJudgement.wrongValue);
      }
    }
  });

  testWidgets('全部答对：逐题推进，结算满足通关', (tester) async {
    await _open(tester);
    final total = p2SpeedQuestions.length;
    for (var i = 0; i < total; i++) {
      expect(find.textContaining('第 ${i + 1} / $total 题'), findsOneWidget);
      await _submit(tester, '${_fmt(p2SpeedQuestions[i].trueSpeedMps)} m/s');
      expect(find.textContaining('回答正确'), findsOneWidget);
      await tester.tap(find.text('下一题'));
      await tester.pump();
    }
    expect(find.textContaining('本关结束：答对 $total / $total'), findsOneWidget);
    expectSettlementShown();
    expect(find.textContaining('已通关'), findsOneWidget);
  });

  testWidgets('单位反馈：缺单位、非速度单位', (tester) async {
    await _open(tester);
    await _submit(tester, _fmt(p2SpeedQuestions.first.trueSpeedMps));
    // PH-IN-166：漏写单位只提示，不记错、不锁定，补上单位再交即算对。
    expect(find.textContaining('别忘了写单位'), findsOneWidget);
    expect(find.text('下一题'), findsNothing);
    await _submit(tester, '${_fmt(p2SpeedQuestions.first.trueSpeedMps)} m/s');
    expect(find.textContaining('回答正确'), findsOneWidget);
    await tester.tap(find.text('下一题'));
    await tester.pump();
    await _submit(tester, '${_fmt(p2SpeedQuestions[1].trueSpeedMps)} m');
    expect(find.textContaining('这不是速度的单位'), findsOneWidget);
  });

  testWidgets('无法识别的输入不计入作答，可改后再交', (tester) async {
    await _open(tester);
    await _submit(tester, '很快');
    expect(find.textContaining('请按「数值 单位」的格式输入'), findsOneWidget);
    expect(find.text('确认'), findsOneWidget);
    expect(
      find.textContaining('第 1 / ${p2SpeedQuestions.length} 题'),
      findsOneWidget,
    );
    await _submit(tester, '${_fmt(p2SpeedQuestions.first.trueSpeedMps)} m/s');
    expect(find.textContaining('回答正确'), findsOneWidget);
  });

  testWidgets('全部答错：结算未通关', (tester) async {
    await _open(tester);
    final total = p2SpeedQuestions.length;
    for (var i = 0; i < total; i++) {
      await _submit(
        tester,
        '${_fmt(p2SpeedQuestions[i].trueSpeedMps * 2)} m/s',
      );
      expect(find.textContaining('再算一下'), findsOneWidget);
      await tester.tap(find.text('下一题'));
      await tester.pump();
    }
    expect(find.textContaining('本关结束：答对 0 / $total'), findsOneWidget);
    expect(find.textContaining('未通关'), findsOneWidget);
  });
}
