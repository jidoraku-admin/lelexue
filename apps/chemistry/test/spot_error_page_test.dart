import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/experiment_models.dart';
import 'package:lelexue_chemistry/slices/experiment/spot_error_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

SpotErrorExperiment _real() => parseExperimentSet(
  File('assets/rj/g9a/data/chemistry_unit4_experiments.json')
      .readAsStringSync(),
).spotErrors.first;

SpotErrorExperiment _legacy() => SpotErrorExperiment.fromJson({
  'id': 'L1',
  'hotspots': [
    {'id': 'a', 'label': '甲', 'isError': true, 'explain': '甲错'},
    {'id': 'b', 'label': '乙', 'isError': false, 'explain': '乙对'},
  ],
});

Widget _app(SpotErrorExperiment e, {void Function(bool)? onFinished}) =>
    MaterialApp(
      home: SpotErrorPage(experiment: e, onFinished: onFinished),
    );

Future<void> _tapSpot(WidgetTester t, String id) async {
  await t.ensureVisible(find.byKey(Key('spot-$id')));
  await t.tap(find.byKey(Key('spot-$id')));
  await t.pump();
}

void main() {
  spotFigureTests();
  test('数据：至少一个错误处、id 唯一、带 rect', () {
    final e = _real();
    expect(e.errorCount, greaterThan(0));
    expect(e.hotspots.map((h) => h.id).toSet().length, e.hotspots.length);
    expect(e.hasStage, isTrue);
    expect(
      () => SpotErrorExperiment.fromJson({
        'id': 'x',
        'hotspots': [
          {'id': 'a', 'label': 'a', 'isError': true, 'explain': 'a'},
          {'id': 'a', 'label': 'b', 'isError': false, 'explain': 'b'},
        ],
      }),
      throwsFormatException,
    );
  });

  test('旧数据无 rect 仍可解析', () {
    final e = _legacy();
    expect(e.hasStage, isFalse);
    expect(e.hotspots.first.rect, isNull);
  });

  testWidgets('先读安全提示，保留不在家操作', (tester) async {
    await tester.pumpWidget(_app(_real()));
    expect(find.byKey(const Key('safety-gate')), findsOneWidget);
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    expect(find.byKey(const Key('spot-stage')), findsOneWidget);
    expect(find.textContaining('不在家操作'), findsOneWidget);
  });

  testWidgets('点非错误热点不完成也不扣分；找全后完成', (tester) async {
    final e = _real();
    bool? fin;
    await tester.pumpWidget(_app(e, onFinished: (v) => fin = v));
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    final ok = e.hotspots.firstWhere((h) => !h.isError);
    await _tapSpot(tester, ok.id);
    expect(find.text('这里没问题，再找找。'), findsOneWidget);
    expect(fin, isNull);
    expect(find.byKey(const Key('spot-done')), findsNothing);
    for (final h in e.hotspots.where((h) => h.isError)) {
      expect(fin, isNull);
      await _tapSpot(tester, h.id);
    }
    expect(fin, isTrue);
    expect(find.byKey(const Key('spot-done')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('spot-finish')));
    await tester.tap(find.byKey(const Key('spot-finish')));
    await tester.pump();
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.byType(SettlementPanel), findsOneWidget);
    // 决定 0094：找错结算页 golden 图。
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/spot_error_settlement.png'),
    );
  });

  testWidgets('旧数据以列表形式作答', (tester) async {
    bool? fin;
    await tester.pumpWidget(_app(_legacy(), onFinished: (v) => fin = v));
    expect(find.byKey(const Key('spot-list')), findsOneWidget);
    await _tapSpot(tester, 'a');
    expect(fin, isTrue);
  });
}

void spotFigureTests() {
  test('第四单元查错有装置图和入口名称，不露内部编号', () {
    final e = _real();
    expect(e.figure, isNotNull);
    expect(File('assets/rj/g9a/${e.figure}').existsSync(), isTrue);
    expect(e.title, '过滤装置');
  });

  testWidgets('有装置图：点错一次结算少算一处，说明与星级一致', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_app(_real()));
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    expect(find.textContaining('点错一次，结算时少算一处'), findsOneWidget);
    expect(find.bySemanticsLabel('装置图'), findsOneWidget);
    await _tapSpot(tester, 'paper'); // 没错处：算一次点错
    for (final id in ['level', 'rod', 'beaker']) {
      await _tapSpot(tester, id);
    }
    expect(find.byKey(const Key('spot-done')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('spot-finish')));
    await tester.tap(find.byKey(const Key('spot-finish')));
    await tester.pump();
    expect(find.textContaining('一次答对 2 /'), findsOneWidget);
    await tester.binding.setSurfaceSize(null);
  });
}
