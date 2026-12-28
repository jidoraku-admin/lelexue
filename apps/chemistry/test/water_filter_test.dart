import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/water_filter_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/water_filter/water_filter_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

WaterFilterSpec _spec() => parseWaterFilter(
  File('assets/rj/g9a/data/chemistry_water_filter.json').readAsStringSync(),
);

WaterRun _run(WaterFilterSpec s, List<String> ids) => runWaterFilter(s, [
  for (final id in ids) s.layers.firstWhere((l) => l.id == id),
]);

void main() {
  test('不同合理搭法都能过，不合理的搭法过不了并给出原因', () {
    final s = _spec();
    expect(_run(s, ['stone', 'sand', 'cotton', 'charcoal']).passed, isTrue);
    expect(_run(s, ['stone', 'sand', 'charcoal']).passed, isTrue);
    final sandOnly = _run(s, ['sand']);
    expect(sandOnly.passed, isFalse);
    expect(sandOnly.notes.first.bad, isTrue, reason: '大颗粒多，细沙放最上面会堵');
    final charcoalFirst = _run(s, ['charcoal', 'stone', 'sand']);
    expect(charcoalFirst.passed, isFalse);
    expect(charcoalFirst.advice, contains('放在吸附层前面'));
    final noColor = _run(s, ['stone', 'sand', 'cotton']);
    expect(noColor.passed, isFalse);
    expect(noColor.advice, contains('色素'));
  });

  testWidgets('页面：选层、倒浑水、第一次就成功走到结算', (tester) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: WaterFilterPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          spec: _spec(),
        ),
      ),
    );
    FilledButton pour() =>
        tester.widget<FilledButton>(find.byKey(const Key('wf-pour')));
    expect(pour().onPressed, isNull);
    for (final id in ['stone', 'sand', 'charcoal']) {
      await tester.tap(find.byKey(Key('wf-add-$id')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('wf-pour')));
    await tester.pump();
    expect(find.byKey(const Key('wf-result')), findsOneWidget);
    expect(find.byKey(const Key('wf-next')), findsOneWidget);
    await tester.tap(find.byKey(const Key('wf-next')));
    await tester.pump();
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });

  testWidgets('页面：搭得不对时给建议，可上移、删除后重试', (tester) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: WaterFilterPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          spec: _spec(),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('wf-add-sand')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('wf-pour')));
    await tester.pump();
    expect(find.byKey(const Key('wf-next')), findsNothing);
    expect(find.byKey(const Key('wf-advice')), findsOneWidget);
    await tester.tap(find.byKey(const Key('wf-del-0')));
    await tester.pump();
    expect(find.byKey(const Key('wf-result')), findsNothing);
    for (final id in ['sand', 'stone', 'charcoal']) {
      await tester.tap(find.byKey(Key('wf-add-$id')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('wf-up-1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('wf-pour')));
    await tester.pump();
    expect(find.byKey(const Key('wf-next')), findsOneWidget);
  });
}
