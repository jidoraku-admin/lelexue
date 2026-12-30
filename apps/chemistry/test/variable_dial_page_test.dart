import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/experiment_models.dart';
import 'package:lelexue_chemistry/slices/experiment/variable_dial_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

VariableControlExperiment _real() => parseExperimentSet(
  File('assets/rj/g9a/data/chemistry_unit7_experiments.json')
      .readAsStringSync(),
).variableControls.first;

VariableControlExperiment _other() => VariableControlExperiment.fromJson({
  'id': 'F1',
  'factors': ['甲', '乙'],
  'varied': '乙',
  'expectedResult': '乙变了就不同',
  'explain': '只改乙。',
});

Widget _app(VariableControlExperiment e, {void Function(bool)? onFinished}) =>
    MaterialApp(
      home: VariableDialPage(experiment: e, onFinished: onFinished),
    );

Future<void> _toggle(WidgetTester t, String f) async {
  await t.ensureVisible(find.byKey(Key('dial-$f')));
  await t.tap(find.byKey(Key('dial-$f')));
  await t.pump();
}

Future<void> _try(WidgetTester t) async {
  await t.ensureVisible(find.text('试一试'));
  await t.tap(find.text('试一试'));
  await t.pump();
}

void main() {
  testWidgets('安全提示先于玩法', (t) async {
    await t.pumpWidget(_app(_real()));
    expect(find.byKey(const Key('safety-gate')), findsOneWidget);
    expect(find.text('试一试'), findsNothing);
    await t.tap(find.text('我读完了'));
    await t.pump();
    expect(find.text('试一试'), findsOneWidget);
  });

  testWidgets('同时改两个只提示、不入记录；只改目标后完成并出休息提示', (t) async {
    final e = _real();
    var finished = false;
    await t.pumpWidget(_app(e, onFinished: (_) => finished = true));
    await t.tap(find.text('我读完了'));
    await t.pump();
    await _toggle(t, e.factors[0]);
    await _toggle(t, e.varied);
    await _try(t);
    expect(find.textContaining('一次只改一个'), findsOneWidget);
    expect(find.byKey(const Key('dial-log')), findsNothing);
    expect(finished, isFalse);
    await _toggle(t, e.factors[0]);
    await _try(t);
    expect(finished, isTrue);
    expect(find.byKey(const Key('dial-log')), findsOneWidget);
    expect(find.byKey(const Key('dial-done')), findsOneWidget);
    expect(find.byType(RestHintBar), findsOneWidget);
  });

  testWidgets('只换数据：另一份 fixture 同一代码跑通', (t) async {
    await t.pumpWidget(_app(_other()));
    await _toggle(t, '乙');
    await _try(t);
    expect(find.byKey(const Key('dial-done')), findsOneWidget);
  });

  testWidgets('不累：无倒计时、无排名', (t) async {
    await t.pumpWidget(_app(_other()));
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.textContaining('排名'), findsNothing);
    expect(find.textContaining('快点'), findsNothing);
  });

  testWidgets('走到结算页能看到乐乐、星级、下一步', (t) async {
    await t.pumpWidget(_app(_other()));
    await _toggle(t, '乙');
    await _try(t);
    await t.ensureVisible(find.byKey(const Key('dial-result')));
    await t.tap(find.byKey(const Key('dial-result')));
    await t.pump();
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.byType(SettlementPanel), findsOneWidget);
    expect(find.textContaining('完成，回到课'), findsWidgets);
    // 决定 0094：结算页 golden 图，证明乐乐、星级、下一步已渲染。
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/variable_dial_settlement.png'),
    );
  });
}
