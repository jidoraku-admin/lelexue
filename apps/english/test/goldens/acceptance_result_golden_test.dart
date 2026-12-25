import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/domain/acceptance_blueprint.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/ui/acceptance_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/unit_files.dart';

/// EN-T-400：验收结果页（通过状态）golden（决定 0094）——390 宽全部答对后截图，含乐乐与星级。
void main() {
  testWidgets('验收：全部答对到结果页并截图', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 900);
    SharedPreferences.setMockInitialValues({});
    final unit = loadUnitFile('pep/unit1.json');
    final bank = loadAcceptanceBank('pep/unit1.json');
    await tester.pumpWidget(
      MaterialApp(
        home: AcceptancePage(
          unit: unit,
          bank: bank,
          progress: Progress(),
          store: const ProgressStore(unitCode: 'Unit 1'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('acceptance-start')));
    await tester.pumpAndSettle();
    final paper = generateAcceptancePaper(
      unit: unit,
      practicedQuestionIds: const {},
      bank: bank,
    );
    var i = 0;
    while (find
        .byKey(const ValueKey<String>('acceptance-next'))
        .evaluate()
        .isNotEmpty) {
      final q = paper.questions[i++];
      await tester.tap(
        find.byKey(ValueKey<String>('acceptance-option-${q.answer}')),
      );
      await tester.pump();
      final last = find.text('提交验收').evaluate().isNotEmpty;
      await tester.tap(find.byKey(const ValueKey<String>('acceptance-next')));
      await tester.pumpAndSettle();
      if (last) break;
    }
    expect(find.text('通过验收！'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('acceptance-mascot')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('acceptance-stars')),
      findsOneWidget,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('acceptance_result.png'),
    );
  });
}
