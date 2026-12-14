import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/growth/growth.dart';
import 'package:lelexue_physics/physics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

// PH-IN-6：入口不传 storage 时读共通持久化存储，重启（重建存储实例）后进度仍在。
void main() {
  tearDown(ProgressStorageHolder.resetForTest);

  testWidgets('重启后入口仍显示已存经验', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final user = UserId('persist-student');
    ProgressStorageHolder.install(
        PersistentProgressStorage(await SharedPreferences.getInstance()));
    await PhysicsGrowthRepository(ProgressStorageHolder.current, userId: user)
        .save(const PhysicsGrowth(xp: 25, granted: {'a#2'}));

    // 「重启」：丢弃存储实例，仅凭底层 prefs 重新注入。
    ProgressStorageHolder.resetForTest();
    ProgressStorageHolder.install(
        PersistentProgressStorage(await SharedPreferences.getInstance()));

    await tester.pumpWidget(MaterialApp(
      home: buildSubjectEntry(
        userId: user,
        subject: SubjectCode.physics,
        onExit: () {},
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('探索员等级 2'), findsOneWidget);
    expect(find.text('经验 5 / 30'), findsOneWidget);
  });
}
