import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'support/unlocked_storage.dart';

// C-IN-1：现象预测、拖拽搭建、步骤排序页可从 buildSubjectEntry 到达。
final Map<String, ProgressStorage> _storage = {};

void main() {
  setUp(() async {
    _storage['u-play-1'] = await unlockedStorage(UserId('u-play-1'));
  });

  testWidgets('首页有三类玩法入口且可进入', (tester) async {
    tester.view.physicalSize = const Size(800, 9000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('u-play-1'),
          storage: _storage['u-play-1'],
          subject: SubjectCode.chemistry,
          onExit: () {},
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await findInEntry(tester, find.textContaining('现象预测 '));
    expect(find.textContaining('现象预测 '), findsWidgets);
    await findInEntry(tester, find.textContaining('拖拽搭建 '));
    expect(find.textContaining('拖拽搭建 '), findsWidgets);
    await findInEntry(tester, find.textContaining('步骤排序 '));
    expect(find.textContaining('步骤排序 '), findsWidgets);
    await findInEntry(tester, find.textContaining('现象预测 '));
    await tester.tap(find.textContaining('现象预测 ').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('安全提示'), findsWidgets);
  });
}
