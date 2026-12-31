import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'support/unlocked_storage.dart';

// PH-IN-73：第三章第 4 课「升华凝华」的练接入三态传送带（操作玩法），从科目入口点得进去。
void main() {
  for (final w in [1280.0]) {
    testWidgets('第三章入口有三态传送带，点进去能看到当前物态（宽 ${w.toInt()}）', (tester) async {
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

      final entry = find.byKey(const Key('entry-ch03-state-conveyor'));
      await tester.scrollUntilVisible(entry, 200);
      await tester.ensureVisible(entry);
      await tester.pump();
      await tester.tap(entry);
      for (var i = 0; i < 30; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
        await tester.pump(const Duration(milliseconds: 600));
      }
      expect(find.textContaining('出「加热」或「冷却」牌'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
