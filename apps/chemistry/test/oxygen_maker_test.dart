import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/oxygen_maker_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/gas_trial/oxygen_maker_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

OxygenSpec _spec() => parseOxygenMaker(
  File('assets/rj/g9a/data/chemistry_oxygen_maker.json').readAsStringSync(),
);

void main() {
  trialTests();
  test('加湿仓有无两种做法都能过；药品不对、漏气、堵住都过不了', () {
    final s = _spec();
    expect(
      runOxygenMaker(s, {
        'react': 'h2o2mno2',
        'humid': 'yes',
        'pipe': 'tight',
      }).passed,
      isTrue,
    );
    expect(
      runOxygenMaker(s, {
        'react': 'h2o2mno2',
        'humid': 'no',
        'pipe': 'tight',
      }).passed,
      isTrue,
    );
    final leak = runOxygenMaker(s, {
      'react': 'h2o2mno2',
      'humid': 'yes',
      'pipe': 'loose',
    });
    expect(leak.passed, isFalse);
    expect(leak.bubbles, lessThan(3));
    final blocked = runOxygenMaker(s, {
      'react': 'h2o2mno2',
      'humid': 'yes',
      'pipe': 'blocked',
    });
    expect(blocked.passed, isFalse);
    expect(blocked.bubbles, 0);
    expect(
      runOxygenMaker(s, {
        'react': 'water',
        'humid': 'yes',
        'pipe': 'tight',
      }).bubbles,
      lessThan(3),
    );
  });

  test('需要加热的药品在简易供氧器里不适用', () {
    final s = _spec();
    for (final id in ['kmno4', 'kclo3']) {
      final r = runOxygenMaker(s, {
        'react': id,
        'humid': 'yes',
        'pipe': 'tight',
      });
      expect(r.passed, isFalse);
      expect(r.lines.first.$2.note, contains('加热'));
    }
  });

  testWidgets('页面：选齐才能试运行，漏气给原因，改好后走到结算', (tester) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: OxygenMakerPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          spec: _spec(),
        ),
      ),
    );
    FilledButton run() =>
        tester.widget<FilledButton>(find.byKey(const Key('ox-run')));
    expect(run().onPressed, isNull);
    for (final k in ['ox-react-h2o2mno2', 'ox-humid-yes', 'ox-pipe-loose']) {
      await tester.tap(find.byKey(Key(k)));
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('ox-run')));
    await tester.pump();
    expect(find.byKey(const Key('ox-next')), findsNothing);
    expect(find.textContaining('漏气'), findsWidgets);
    await tester.tap(find.byKey(const Key('ox-pipe-tight')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('ox-run')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('ox-next')));
    await tester.pump();
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });
}

void trialTests() {
  for (final name in ['lowcarbon', 'fuel']) {
    test('实践活动试验 $name：数据可解析，全选合理做法通过，选错一处不通过', () {
      final s = parseOxygenMaker(
        File('assets/rj/g9a/data/chemistry_trial_$name.json')
            .readAsStringSync(),
      );
      Map<String, String> pick(String? wrongSlot) => {
        for (final slot in s.slots)
          slot.id:
              (slot.id == wrongSlot
                      ? slot.options.firstWhere((o) => !o.ok)
                      : slot.options.firstWhere((o) => o.ok))
                  .id,
      };
      expect(runOxygenMaker(s, pick(null)).passed, isTrue);
      expect(runOxygenMaker(s, pick(null)).bubbles, greaterThan(1));
      for (final slot in s.slots) {
        final r = runOxygenMaker(s, pick(slot.id));
        expect(r.passed, isFalse, reason: '${slot.id} 选错应不通过');
      }
    });
  }
}
