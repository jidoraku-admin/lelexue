import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/experiment_models.dart';
import 'package:lelexue_chemistry/content/phenomenon_model.dart';
import 'package:lelexue_chemistry/slices/phenomenon/phenomenon_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

PredictionExperiment _pred(int unit, int i) => parseExperimentSet(
  File('assets/rj/g9a/data/chemistry_unit${unit}_experiments.json')
      .readAsStringSync(),
).predictions[i];

Map<String, PhenomenonScene> _scenes() => parsePhenomenonScenes(
  File('assets/rj/g9a/data/chemistry_phenomena.json').readAsStringSync(),
);

Widget _app(PredictionExperiment e, {void Function(bool)? onAnswered}) =>
    MaterialApp(
      home: PhenomenonPage(
        experiment: e,
        scene: _scenes()[e.phenomenonKey]!,
        onAnswered: onAnswered,
      ),
    );

Future<void> _playAll(WidgetTester t) async {
  while (find.byKey(const Key('phenomenon-next')).evaluate().isNotEmpty) {
    await t.ensureVisible(find.byKey(const Key('phenomenon-next')));
    await t.tap(find.byKey(const Key('phenomenon-next')));
    await t.pump();
  }
}

Future<void> _readSafety(WidgetTester t) async {
  if (find.text('我读完了').evaluate().isNotEmpty) {
    await t.tap(find.text('我读完了'));
    await t.pump();
  }
}

void main() {
  testWidgets('先显示安全提示；无计时排名', (tester) async {
    final e = _pred(2, 0);
    await tester.pumpWidget(_app(e));
    expect(find.byKey(const Key('safety-gate')), findsOneWidget);
    await _readSafety(tester);
    expect(find.byKey(const Key('phenomenon-start')), findsOneWidget);
    for (final w in ['倒计时', '排名', '快点', '剩余时间']) {
      expect(find.textContaining(w), findsNothing);
    }
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('选预测 → 播放 → 对照；答对一致', (tester) async {
    final e = _pred(2, 0);
    bool? got;
    await tester.pumpWidget(_app(e, onAnswered: (c) => got = c));
    await _readSafety(tester);
    await tester.tap(find.text(e.options[e.answerIndex]));
    await tester.pump();
    await tester.tap(find.byKey(const Key('phenomenon-start')));
    await tester.pump();
    expect(find.byKey(const Key('phenomenon-caption')), findsOneWidget);
    expect(got, isNull);
    await _playAll(tester);
    expect(got, isTrue);
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.byType(SettlementPanel), findsOneWidget);
    expect(find.text('完成，回到课'), findsWidgets);
    // 决定 0094 补充：结算页 golden 图。
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/phenomenon_settlement.png'),
    );
  });

  testWidgets('现象幕画出插图，不再显示方括号占位文字；选错也播放', (tester) async {
    final e = _pred(2, 0);
    await tester.pumpWidget(_app(e));
    await _readSafety(tester);
    final wrong = (e.answerIndex + 1) % e.options.length;
    await tester.tap(find.text(e.options[wrong]));
    await tester.pump();
    await tester.tap(find.byKey(const Key('phenomenon-start')));
    await tester.pump();
    expect(find.byKey(const Key('phenomenon-art')), findsOneWidget);
    expect(find.textContaining('［'), findsNothing);
    // 决定 0094：现象幕画面 golden（预测选错也播放真实现象插图）。
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/phenomenon_play_frame.png'),
    );
  });

  testWidgets('答错不扣分：只出对照与解释', (tester) async {
    final e = _pred(2, 0);
    bool? got;
    await tester.pumpWidget(_app(e, onAnswered: (c) => got = c));
    await _readSafety(tester);
    final wrong = e.options[(e.answerIndex + 1) % e.options.length];
    await tester.tap(find.text(wrong));
    await tester.pump();
    await tester.tap(find.byKey(const Key('phenomenon-start')));
    await tester.pump();
    await _playAll(tester);
    expect(got, isFalse);
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    await tester.tap(find.text('这一局学到了什么'));
    await tester.pump();
    await tester.tap(find.text('这次预测'));
    await tester.pump();
    expect(find.textContaining(e.explain), findsOneWidget);
  });

  testWidgets('选完当场告诉对错；改选后成绩仍按第一次算', (tester) async {
    final e = _pred(2, 0);
    bool? got;
    await tester.pumpWidget(_app(e, onAnswered: (c) => got = c));
    await _readSafety(tester);
    expect(find.byKey(const Key('phenomenon-feedback')), findsNothing);
    final wrong = e.options[(e.answerIndex + 1) % e.options.length];
    await tester.tap(find.text(wrong));
    await tester.pump();
    expect(find.textContaining('这个不对'), findsOneWidget);
    await tester.tap(find.text(e.options[e.answerIndex]));
    await tester.pump();
    expect(find.textContaining('这次对了'), findsOneWidget);
    await tester.tap(find.byKey(const Key('phenomenon-start')));
    await tester.pump();
    await _playAll(tester);
    expect(got, isFalse, reason: '第一次选错，成绩按第一次算');
  });

  testWidgets('只换数据：u6 预测喂同一页面跑通', (tester) async {
    final e = _pred(6, 0);
    await tester.pumpWidget(_app(e));
    await _readSafety(tester);
    await tester.tap(find.text(e.options[e.answerIndex]));
    await tester.pump();
    await tester.tap(find.byKey(const Key('phenomenon-start')));
    await tester.pump();
    await _playAll(tester);
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });
}
