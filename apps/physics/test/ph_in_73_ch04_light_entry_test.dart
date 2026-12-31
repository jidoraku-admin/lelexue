import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:lelexue_physics/templates/t2_light/t2_light_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'support/unlocked_storage.dart';

// PH-IN-73：第四章第 2 课（反射）的练接入光路台（转镜引光），从科目入口点得进去。
void main() {
  testWidgets('第四章入口有 entry-ch04-light-reflect，点进去能看到光路台', (tester) async {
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
    final entry = find.byKey(const Key('entry-ch04-light-reflect'));
    await tester.scrollUntilVisible(entry, 200);
    await tester.ensureVisible(entry);
    await tester.pump();
    await tester.tap(entry);
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 600));
    }
    expect(find.byType(T2LightPathPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
