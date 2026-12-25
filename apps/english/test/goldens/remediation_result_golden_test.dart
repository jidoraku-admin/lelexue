import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/remediation_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-400：验收补救页结算页 golden（决定 0094）——390 宽答完两题后截图，含乐乐、星级与「返回验收」。
void main() {
  testWidgets('补救：答完到结算页并截图', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 900);
    SharedPreferences.setMockInitialValues({});
    Question q(String id) => Question(
      id: id,
      prompt: 'prompt $id',
      options: const ['a', 'b'],
      answer: 0,
      explanation: '',
      knowledgePointId: 'k1',
    );
    final unit = Unit(
      code: 'Unit 1',
      title: 'Unit 1',
      scenario: '',
      characters: const [],
      words: const [],
      knowledgePoints: const [],
      levels: [
        Level(
          id: 'l1',
          stage: Stage.word,
          title: 'l1',
          questions: [q('w1'), q('w2')],
          passRate: 0.8,
        ),
      ],
      validation: 'passed',
    );
    final progress = Progress()..startAcceptanceRemediation(['w1', 'w2']);
    await tester.pumpWidget(
      MaterialApp(
        home: RemediationPage(
          unit: unit,
          progress: progress,
          store: const ProgressStore(unitCode: 'Unit 1'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final next = find.byKey(const ValueKey<String>('remediation-next'));
    for (var i = 0; i < 2; i++) {
      await tester.tap(
        find.byKey(const ValueKey<String>('remediation-option-0')),
      );
      await tester.pump();
      await tester.tap(next);
      await tester.pumpAndSettle();
    }
    expect(find.text('返回验收'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('remediation_result.png'),
    );
  });
}
