import 'package:flutter_test/flutter_test.dart';

import 'support/unlocked_storage.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

// PH-IN-1：第 1 章观察页、第 3 章温度页须从学科入口可达。
void main() {
  testWidgets('入口可进入第一章观测页与第三章温度页', (tester) async {
    tester.view.physicalSize = const Size(800, 4000);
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

    await tester.tap(find.byKey(const Key('entry-ch01-observation')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('obs-predict-faster')), findsOneWidget);
    await tester.tap(find.byKey(const Key('lesson-close')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('entry-ch03-temperature')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry-ch03-temperature')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('entry-ch03-temperature')), findsNothing);
  });
}
