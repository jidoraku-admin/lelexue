import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:shared/core/core.dart';

import 'support/unlocked_storage.dart';

// PH-IN-43 第五章：重做游戏「摄影棚」已接进目录，原独立选择关入口已隐藏。
void main() {
  for (final w in [390.0, 1280.0]) {
    testWidgets('第五章入口显示摄影棚、隐藏原选择关（宽 ${w.toInt()}）', (tester) async {
      tester.view.physicalSize = Size(w, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: buildSubjectEntry(
          expandPractice: true,
          userId: UserId('test-student'),
          storage: unlockedPhysicsStorage(UserId('test-student')),
          subject: SubjectCode.physics,
          onExit: () {},
          learnData: Future.value(const {}),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('entry-level-ch05-lens-concept')),
          findsNothing);
      expect(find.byKey(const Key('entry-level-ch05-lens-application')),
          findsNothing);
      final entry = find.byKey(const Key('entry-ch05-camera-studio'));
      await tester.scrollUntilVisible(entry, 200);
      await tester.ensureVisible(entry);
      await tester.pump();
      await tester.tap(entry);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byKey(const Key('entry-ch05-camera-studio')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
