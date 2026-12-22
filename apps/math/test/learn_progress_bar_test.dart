import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:shared/widgets/lx_ui.dart';

void main() {
  for (final w in [390.0, 1280.0]) {
    testWidgets('MA-66 学页有进度条游标（宽 ${w.toInt()}）', (t) async {
      t.view.physicalSize = Size(w, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: LearnPage(
            title: '学',
            lesson: LearnLesson('x', const [
              LearnScreen(type: 'scene', text: '情境'),
              LearnScreen(type: 'keypoints', text: '要点', keyPoints: ['a']),
            ]),
            onLearned: () {},
          ),
        ),
      );
      expect(find.byType(LessonProgressBar), findsOneWidget);
      expect(find.text('第 1 / 2 题'), findsOneWidget);
    });
  }
}
