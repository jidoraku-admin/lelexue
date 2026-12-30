import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_chemistry/content/experiment_models.dart';
import 'package:lelexue_chemistry/slices/experiment/prediction_page.dart';
import 'package:shared/widgets/widgets.dart';

Map<String, dynamic> _pred({String safety = '先读提示', int answer = 1}) => {
  'id': 'p1',
  'unit': 'U2',
  'safety': safety,
  'setup': '装置已摆好',
  'options': ['甲', '乙'],
  'answer': answer,
  'explain': '原因',
  'phenomenonKey': 'k1',
  'source': 'P1',
};

void main() {
  test('解析三类实验并校验', () {
    final raw = jsonEncode({
      'predictions': [_pred()],
      'variableControls': [
        {
          'id': 'v1',
          'factors': ['可燃物', '温度', '氧气'],
          'varied': '可燃物',
          'expectedResult': '结果',
          'explain': '解释',
        },
      ],
      'spotErrors': [
        {
          'id': 's1',
          'hotspots': [
            {'id': 'h1', 'label': 'A', 'isError': true, 'explain': 'x'},
            {'id': 'h2', 'label': 'B', 'isError': false, 'explain': 'y'},
          ],
        },
      ],
    });
    final s = parseExperimentSet(raw);
    expect(s.predictions.single.needsSafetyGate, isTrue);
    expect(s.spotErrors.single.errorCount, 1);
  });

  test('非法数据抛出 FormatException', () {
    expect(() => parseExperimentSet('{}'), throwsFormatException);
    expect(
      () => parseExperimentSet(
        jsonEncode({
          'predictions': [_pred(answer: 5)],
        }),
      ),
      throwsFormatException,
    );
    expect(
      () => parseExperimentSet(
        jsonEncode({
          'predictions': [_pred(), _pred()],
        }),
      ),
      throwsFormatException,
    );
  });

  test('变量控制判定：恰好一个变量', () {
    final v = VariableControlExperiment.fromJson({
      'id': 'v',
      'factors': ['可燃物', '温度'],
      'varied': '可燃物',
      'expectedResult': 'r',
      'explain': 'e',
    });
    expect(v.judge({'可燃物'}), isNull);
    expect(v.judge({'可燃物', '温度'}), contains('同时改变'));
    expect(v.judge({'温度'}), contains('只改变'));
    expect(v.judge({}), contains('没有改变'));
  });

  testWidgets('现象预测：安全提示读完才进入，答错不扣分并给解释', (tester) async {
    bool? result;
    final e = PredictionExperiment.fromJson(_pred());
    await tester.pumpWidget(
      MaterialApp(
        home: PredictionPage(experiment: e, onAnswered: (c) => result = c),
      ),
    );
    expect(find.byKey(const Key('safety-gate')), findsOneWidget);
    expect(find.text('甲'), findsNothing);
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    await tester.tap(find.text('甲'));
    await tester.pump();
    expect(result, isFalse);
    expect(find.textContaining('再想想'), findsOneWidget);
    expect(find.text('原因'), findsOneWidget);
    // 走到结算页：乐乐、星级、下一步。
    await tester.tap(find.byKey(const Key('prediction-finish')));
    await tester.pump();
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.text('完成，回到课'), findsOneWidget);
    // 决定 0094 补充：结算页 golden 图，证明乐乐、星级、下一步已渲染。
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/prediction_settlement.png'),
    );
  });

  testWidgets('无安全提示的实验直接进入预测', (tester) async {
    final e = PredictionExperiment.fromJson(_pred(safety: ''));
    await tester.pumpWidget(MaterialApp(home: PredictionPage(experiment: e)));
    expect(find.byKey(const Key('safety-gate')), findsNothing);
    expect(find.text('乙'), findsOneWidget);
  });
}
