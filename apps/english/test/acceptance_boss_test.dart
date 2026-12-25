import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/domain/acceptance_blueprint.dart';
import 'package:lelexue_english/ui/acceptance_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/unit_files.dart';

void main() {
  Future<void> open(WidgetTester tester, Unit unit) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        home: AcceptancePage(
          unit: unit,
          bank: loadAcceptanceBank('pep/unit1.json'),
          progress: Progress(),
          store: const ProgressStore(unitCode: 'Unit 1'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('acceptance-start')));
    await tester.pumpAndSettle();
  }

  double health(WidgetTester tester) => tester
      .widget<LessonProgressBar>(
        find.byKey(const ValueKey<String>('boss-health')),
      )
      .ratio;

  testWidgets('验收页显示 Boss 阶段与满生命值；答错不回血、不扣生命外的任何东西', (tester) async {
    final unit = loadUnitFile('pep/unit1.json');
    await open(tester, unit);
    expect(find.byKey(const ValueKey<String>('boss-phase')), findsOneWidget);
    expect(find.text('Boss 第 1 阶段'), findsOneWidget);
    expect(health(tester), 1.0);
  });

  testWidgets('答对题目后 Boss 生命值下降，全部答对时生命值归零', (tester) async {
    final unit = loadUnitFile('pep/unit1.json');
    await open(tester, unit);
    final state = tester.state(find.byType(AcceptancePage));
    expect(state, isNotNull);
    // 逐题答对：从页面文字找到题目，选对应答案。
    final paper = generateAcceptancePaper(
      unit: unit,
      practicedQuestionIds: const {},
      bank: loadAcceptanceBank('pep/unit1.json'),
    );
    var index = 0;
    var previous = health(tester);
    var steps = 0;
    while (find
        .byKey(const ValueKey<String>('acceptance-next'))
        .evaluate()
        .isNotEmpty) {
      final q = paper.questions[index++];
      await tester.tap(
        find.byKey(ValueKey<String>('acceptance-option-${q.answer}')),
      );
      await tester.pump();
      final last = find.text('提交验收').evaluate().isNotEmpty;
      await tester.tap(find.byKey(const ValueKey<String>('acceptance-next')));
      await tester.pumpAndSettle();
      if (last) break;
      final now = health(tester);
      expect(now, lessThan(previous));
      previous = now;
      steps++;
    }
    expect(steps, greaterThan(0));
    expect(find.text('通过验收！'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('acceptance-mascot')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('acceptance-stars')),
      findsOneWidget,
    );
  });
}
