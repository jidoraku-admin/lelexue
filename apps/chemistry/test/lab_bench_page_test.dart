import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/lab_bench_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/lab_bench/lab_bench_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart';

LabBenchQuestion _q() => parseLabBenchQuestions(
  File('assets/rj/g9a/data/chemistry_lab_bench.json').readAsStringSync(),
).first;

// 只换数据：u04.a2 氧气制取的 fixture，同一份代码跑通。
const _u04Fixture = '''
{"questions": [{
  "id": "fx-u04", "knowledgePointId": "chemistry.g9.v1.u04.k001",
  "title": "实验台：检查装置", "groupSize": 2, "explain": "先查气密性再加药品。",
  "apparatusList": ["导管", "烧杯"],
  "steps": [
    {"apparatus": "导管", "action": "连接", "resultState": "导管已连好。", "errorHint": "先把装置接好。"},
    {"apparatus": "烧杯", "action": "放置", "resultState": "导管一端浸入水中。", "errorHint": "需要一个盛水的容器。"}]}]}
''';

Widget _app(ChemistryScoring s, LabBenchQuestion q) => MaterialApp(
  home: LabBenchPage(scoring: s, question: q),
);

Future<void> _do(WidgetTester t, String app, String act) async {
  for (final k in ['lab-app-$app', 'lab-act-$act', 'lab-run']) {
    await t.ensureVisible(find.byKey(Key(k)));
    await t.tap(find.byKey(Key(k)));
    await t.pump();
  }
}

void main() {
  testWidgets('能进入；先显示安全提示；无计时与排名', (tester) async {
    await tester.pumpWidget(_app(ChemistryScoring(userId: UserId('u')), _q()));
    expect(find.textContaining('安全提示'), findsOneWidget);
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    expect(find.text('仅作教材实验示意，不在家操作'), findsOneWidget);
    for (final w in ['倒计时', '排名', '快点', '剩余时间']) {
      expect(find.textContaining(w), findsNothing);
    }
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('做错只出再试试提示、台面不前进；做对台面出现状态', (tester) async {
    final q = _q();
    await tester.pumpWidget(_app(ChemistryScoring(userId: UserId('u')), q));
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    final s0 = q.steps[0];
    await _do(tester, s0.apparatus, '倾倒');
    expect(find.byKey(const Key('lab-hint')), findsOneWidget);
    expect(find.textContaining('再试试'), findsOneWidget);
    expect(find.byKey(const Key('lab-log-0')), findsNothing);
    expect(find.textContaining(s0.resultState), findsNothing);
    await _do(tester, s0.apparatus, s0.action);
    expect(find.byKey(const Key('lab-log-0')), findsOneWidget);
    await tester.tap(find.byKey(const Key('lab-undo')));
    await tester.pump();
    expect(find.byKey(const Key('lab-log-0')), findsNothing);
  });

  testWidgets('一组做完出正向反馈与休息提示', (tester) async {
    final q = _q();
    await tester.pumpWidget(_app(ChemistryScoring(userId: UserId('u')), q));
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    for (final s in q.steps) {
      await _do(tester, s.apparatus, s.action);
    }
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.byType(SettlementPanel), findsOneWidget);
    expect(find.byType(Mascot), findsWidgets);
    expect(find.text('下一步'), findsWidgets);
    await tester.tap(find.text('这一局学到了什么'));
    await tester.pump();
    await tester.tap(find.text(q.title));
    await tester.pump();
    expect(find.textContaining(q.explain), findsOneWidget);
  });

  testWidgets('只换数据：u04 fixture 喂同一页面跑通', (tester) async {
    final q = parseLabBenchQuestions(_u04Fixture).first;
    await tester.pumpWidget(_app(ChemistryScoring(userId: UserId('u')), q));
    for (final s in q.steps) {
      await _do(tester, s.apparatus, s.action);
    }
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });

  testWidgets('台面有示意图，做对一步后图随状态重绘', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LabBenchPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          question: parseLabBenchQuestions(_u04Fixture).first,
        ),
      ),
    );
    await tester.ensureVisible(find.byKey(const Key('lab-art')));
    expect(find.byKey(const Key('lab-art')), findsOneWidget);
    CustomPaint paint() => tester.widget<CustomPaint>(
      find.descendant(
        of: find.byKey(const Key('lab-art')),
        matching: find.byType(CustomPaint),
      ),
    );
    expect((paint().painter! as LabBenchArtPainter).states, isEmpty);
    await _do(tester, '导管', '连接');
    expect((paint().painter! as LabBenchArtPainter).states.length, 1);
  });
}
