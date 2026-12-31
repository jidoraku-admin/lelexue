import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:lelexue_physics/templates/t2_light/camera_studio_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'support/unlocked_storage.dart';

// PH-IN-73：第五章第 2、4 课的练接入摄影棚（照相机、投影仪、放大镜），从科目入口点得进去。
void main() {
  testWidgets('第五章入口有 entry-ch05-camera-projector，点进去能看到摄影棚', (tester) async {
    tester.view.physicalSize = const Size(390, 4000);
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
    final entry = find.byKey(const Key('entry-ch05-camera-projector'));
    await tester.scrollUntilVisible(entry, 200);
    await tester.ensureVisible(entry);
    await tester.pump();
    await tester.tap(entry);
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 600));
    }
    expect(find.byType(CameraStudioPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
