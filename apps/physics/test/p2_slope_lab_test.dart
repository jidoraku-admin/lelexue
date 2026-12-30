import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/p2_slope_lab_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/p2_measure.dart';

// 课本「测量小车的平均速度」：全程 → 金属片移到中点 → 算下半程。
final _texts = {
  'title': '斜面测速台',
  'intro': 'intro',
  'step1': '第一步',
  'step2': '第二步',
  'movePlate': 'moved',
  'toCalc': '去算速度',
  'dataTable': 's1={s1} t1={t1} s2={s2} t2={t2}',
  'ask1': '问1',
  'ask2': '问2',
  'ask3': '问3 s3={s3} t3={t3}',
  'answerHint': 'hint',
  'feedbackCorrect': '回答正确',
  'feedbackWrongValue': '再算一下',
  'feedbackWrongUnit': 'unit',
  'feedbackMissingUnit': 'miss',
  'feedbackUnparsable': 'bad',
  'next': '下一问',
  'confirm': '确认',
  'summary': '答对 {correct} / {total}',
  'afterAll': 'after',
  'learn': 'learn',
  'benchStart': '起点',
  'benchFinish': '金属片',
  'benchStep1': 'b1',
  'benchReading': '读数 {x}',
  'benchDistOk': 'ok {s}',
  'benchDistShort': '短了 {x}',
  'benchDistLong': '长了 {x}',
  'benchStep2': 'b2',
  'benchStopwatch': '{t}',
  'benchStartBtn': '开始',
  'measureDistBtn': '记下路程',
  'measureTimeBtn': '停止',
  'measureDist': 's={v}',
  'measureTime': 't={v}',
  'benchTimeOk': '✓ {t}',
  'benchTimeEarly': 'early',
  'benchTimeLate': 'late',
};

void main() {
  testWidgets('先测全程，再测上半程，再算三个速度', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: P2SlopeLabPage(texts: _texts)));
    expect(find.text('第一步'), findsOneWidget);
    await measureP2(tester);
    expect(find.text('第二步'), findsOneWidget);
    expect(find.text('去算速度'), findsNothing);
    await measureP2(tester);
    await tester.tap(find.text('去算速度'));
    await tester.pump();
    expect(find.textContaining('s1=0.9'), findsOneWidget);
    expect(find.textContaining('s2=0.45'), findsOneWidget);
    // v1 = 0.9/3.0 = 0.3，v2 = 0.45/2.1 ≈ 0.214，v3 = 0.45/0.9 = 0.5
    for (final a in ['0.3 m/s', '0.214 m/s', '0.5 m/s']) {
      await tester.enterText(find.byKey(const Key('slope-answer')), a);
      await tester.tap(find.text('确认'));
      await tester.pump();
      expect(find.textContaining('回答正确'), findsOneWidget);
      await tester.tap(find.text('下一问'));
      await tester.pump();
    }
    expect(find.byKey(const Key('slope-settlement')), findsOneWidget);
  });

  testWidgets('下半程速度不能直接拿全程速度充数', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: P2SlopeLabPage(texts: _texts)));
    await measureP2(tester);
    await measureP2(tester);
    await tester.tap(find.text('去算速度'));
    await tester.pump();
    for (final a in ['0.3 m/s', '0.214 m/s']) {
      await tester.enterText(find.byKey(const Key('slope-answer')), a);
      await tester.tap(find.text('确认'));
      await tester.pump();
      await tester.tap(find.text('下一问'));
      await tester.pump();
    }
    await tester.enterText(find.byKey(const Key('slope-answer')), '0.3 m/s');
    await tester.tap(find.text('确认'));
    await tester.pump();
    expect(find.textContaining('再算一下'), findsOneWidget);
  });

  testWidgets('不用键盘：点按钮调数值和单位也能作答', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: P2SlopeLabPage(texts: _texts)));
    await measureP2(tester);
    await measureP2(tester);
    await tester.tap(find.text('去算速度'));
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const Key('slope-step-p0.1')));
      await tester.pump();
    }
    final tf = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const Key('slope-answer')),
        matching: find.byType(TextField),
      ),
    );
    expect(tf.controller!.text, '0.30 m/s');
    await tester.tap(find.byKey(const Key('slope-unit-km/h')));
    await tester.pump();
    expect(tf.controller!.text, '0.30 km/h');
    await tester.tap(find.byKey(const Key('slope-unit-m/s')));
    await tester.pump();
    await tester.tap(find.text('确认'));
    await tester.pump();
    expect(find.textContaining('回答正确'), findsOneWidget);
  });
}
