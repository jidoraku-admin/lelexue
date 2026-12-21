import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'toc_fixture.dart';

import 'package:lelexue_chinese/domain/chinese_progress.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

// CH-60-e：入口默认使用 hub 注入的持久化进度存储，重启（重建入口）不清空。
void main() {
  tearDown(ProgressStorageHolder.resetForTest);

  testWidgets('默认存储取自 hub 注入：写入的进度在重启后仍在', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final uid = UserId('u-persist-1');

    // 第一次运行：注入持久化存储并记录通关步骤。
    ProgressStorageHolder.install(await PersistentProgressStorage.open());
    await ChineseProgressRepository(
      ProgressStorageHolder.current,
      userId: uid,
    ).completeStep(1, 'match');

    // 模拟重启：丢弃内存状态，仅按落盘内容重新注入。
    ProgressStorageHolder.resetForTest();
    ProgressStorageHolder.install(await PersistentProgressStorage.open());

    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          tocLoader: testTocLoader,
          userId: uid,
          subject: SubjectCode.chinese,
          onExit: () {},
          loader: () => Completer<ChineseUnitData>().future,
        ),
      ),
    );
    await tester.pump();
    final entry = tester.widget<ChineseEntry>(find.byType(ChineseEntry));
    expect(identical(entry.storage, ProgressStorageHolder.current), isTrue);
    expect(ProgressStorageHolder.isPersistent, isTrue);
    final p = await ChineseProgressRepository(
      entry.storage!,
      userId: uid,
    ).load(1);
    expect(p.completedSteps, contains('match'));
  });

  testWidgets('未注入时回退进程内存储，入口仍可用', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          tocLoader: testTocLoader,
          userId: UserId('u-persist-2'),
          subject: SubjectCode.chinese,
          onExit: () {},
          loader: () => Completer<ChineseUnitData>().future,
        ),
      ),
    );
    expect(ProgressStorageHolder.isPersistent, isFalse);
    expect(find.textContaining('乐乐学·语文'), findsOneWidget);
  });
}
