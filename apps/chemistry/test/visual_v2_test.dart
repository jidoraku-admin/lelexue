import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/e1_collect_method/e1_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart';

import 'unit1_fixture.dart';

/// 视觉 v2（C-IN-25）：课内外框、选项大卡、反馈面板改用共通组件，主路径无 Material 默认按钮。
void main() {
  for (final w in [390.0, 1280.0]) {
    testWidgets('宽 $w：题页用 LessonScaffold 与共用选项 PracticeOption，无默认灰按钮，不溢出', (
      tester,
    ) async {
      tester.view.physicalSize = Size(w, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final scoring = ChemistryScoring(userId: UserId('v2-user'));
      await tester.pumpWidget(
        MaterialApp(
          home: E1Page(scoring: scoring, questions: e1Questions),
        ),
      );
      await tester.pump();
      expect(find.byType(LessonScaffold), findsOneWidget);
      expect(find.byType(PracticeOption), findsWidgets);
      expect(find.byType(OutlinedButton), findsNothing);
      expect(find.byType(ElevatedButton), findsNothing);

      final q = e1Questions.first;
      final wrong = (q.answerIndex + 1) % q.options.length;
      await tester.tap(find.text(q.options[wrong]));
      await tester.pump();
      // 讲解框是题卡下面与题卡同宽的一块，不再是底部浮层 FeedbackSheet。
      expect(find.byType(FeedbackSheet), findsNothing);
      expect(find.byKey(const Key('quiz-feedback')), findsOneWidget);
      expect(find.textContaining('再想想。正确答案是：'), findsOneWidget);
      expect(find.byType(Mascot), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('答对：题卡下面出绿色讲解框', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('v2-user2'));
    await tester.pumpWidget(
      MaterialApp(
        home: E1Page(scoring: scoring, questions: e1Questions),
      ),
    );
    final q = e1Questions.first;
    await tester.tap(find.text(q.options[q.answerIndex]));
    await tester.pump();
    expect(find.byKey(const Key('quiz-feedback')), findsOneWidget);
    expect(find.textContaining('答对了！'), findsOneWidget);
  });
}
