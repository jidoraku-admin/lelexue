import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/growth/growth.dart';
import 'package:lelexue_physics/physics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(ProgressStorageHolder.resetForTest);

  testWidgets('hub 注入持久化存储后，入口读到重启前写入的经验', (tester) async {
    final user = UserId('persist-student');
    SharedPreferences.setMockInitialValues({});
    final first =
        PersistentProgressStorage(await SharedPreferences.getInstance());
    await PhysicsGrowthRepository(first, userId: user)
        .save(const PhysicsGrowth(xp: 25, granted: {'a#2'}));

    // 模拟重启：重新取 SharedPreferences 并重新注入。
    ProgressStorageHolder.install(
        PersistentProgressStorage(await SharedPreferences.getInstance()));
    await tester.pumpWidget(MaterialApp(
      home: buildSubjectEntry(
        expandPractice: true,
        userId: user,
        subject: SubjectCode.physics,
        onExit: () {},
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('经验 5 / 30'), findsOneWidget);
  });
}
