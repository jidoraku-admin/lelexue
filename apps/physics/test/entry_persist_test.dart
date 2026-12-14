import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/chapter_progress.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(ProgressStorageHolder.resetForTest);

  testWidgets('入口默认用持久化存储：重启后已通过的 Boss 仍在', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final first =
        PersistentProgressStorage(await SharedPreferences.getInstance());
    ProgressStorageHolder.install(first);
    await ChapterProgressRepository(first, userId: UserId('u1'))
        .save(const ChapterProgress().withBoss(1));

    // 模拟重启：重新打开同一份底层数据并注入。
    final second =
        PersistentProgressStorage(await SharedPreferences.getInstance());
    ProgressStorageHolder.install(second);
    await tester.pumpWidget(MaterialApp(
      home: buildSubjectEntry(
        userId: UserId('u1'),
        subject: SubjectCode.physics,
        onExit: () {},
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('已通过 1 / 6 章 Boss'), findsOneWidget);
  });
}
