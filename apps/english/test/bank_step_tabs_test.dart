import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/lesson_catalog.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// EN-T-490 ②：听选、补全对话作答页要有课内外框的「学→练→闯」环节条。
void main() {
  const cases = [
    (LessonStepKind.listen, 'unit1_listen_choose.json'),
    (LessonStepKind.dialogue, 'unit1_complete_dialogue.json'),
  ];
  for (final c in cases) {
    testWidgets('${c.$1.name} 作答页带环节条（练）', (tester) async {
      final src = await rootBundle.loadString(
        'assets/data/pep/question_bank/${c.$2}',
      );
      final (filtered, _) = filterBankByLesson(src, 1);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: BankStepPage(
            step: LessonStep(
              kind: c.$1,
              bankSource: filtered,
              level: const Level(
                id: 'lesson-1-x',
                stage: Stage.use,
                title: 'Lesson 1',
                questions: [],
                passRate: 0.6,
              ),
            ),
            onFinished: (_, _) async {},
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(LessonScaffold), findsOneWidget);
      expect(find.text('Lesson 1 · 练'), findsOneWidget);
    });
  }
}
