import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:lelexue_chemistry/slices/lab_bench/lab_bench_page.dart';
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
    await findInEntry(tester, find.textContaining('现象预测'));
    expect(find.textContaining('现象预测'), findsWidgets);
    await findInEntry(tester, find.textContaining('拖拽搭建'));
    expect(find.textContaining('拖拽搭建'), findsWidgets);
    await findInEntry(tester, find.textContaining('步骤排序'));
    expect(find.textContaining('步骤排序'), findsWidgets);
    await findInEntry(tester, find.textContaining('现象预测'));
    await tester.tap(find.textContaining('现象预测').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('安全提示'), findsWidgets);
  });

  // C-IN-72：查错、变量旋钮、粒子台三页须从课内入口进入。
  testWidgets('查错、变量旋钮、粒子台有课内入口', (tester) async {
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
    for (final (lesson, key) in [
      ('u04.l1', 'chem-lesson-u04.l1-spot-U4-X4-1-a'),
      ('u07.a4', 'chem-lesson-u07.a4-dial-U7-X7-1-a'),
      // 同类粒子台两道以上合成一个连续出题入口（配平 5 题）；搭化学式 7 题走课题3的拖拽搭建。
      ('u05.l2', 'chem-lesson-u05.l2-particle-run-particle-u05-mg'),
      // C-IN-221：水通电粒子台归课题2（k005），不再放课题1。
      ('u04.l2', 'chem-lesson-u04.l2-particle-particle-u04-water-ratio'),
    ]) {
      await findInEntry(tester, find.byKey(Key('chem-lesson-$lesson')));
      await findInEntry(tester, find.byKey(Key(key)));
      expect(find.byKey(Key(key)), findsOneWidget, reason: key);
    }
    // 课题3 物质组成的表示：搭化学式 7 题走拖拽搭建，不在课题1。
    await findInEntry(tester, find.byKey(const Key('chem-lesson-u04.l3')));
    await findInEntry(tester, find.textContaining('搭分子（连做 7 关）'));
    expect(find.textContaining('搭分子（连做 7 关）'), findsOneWidget);
  });
  // C-IN-74：u01.l2 现象选择已换成实验台与仪器配对，入口可点进去。
  testWidgets('u01.l2 课内有实验台与仪器归位入口且实验台可进入', (tester) async {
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
    await findInEntry(tester, find.byKey(const Key('chem-lesson-u01.l2')));
    await findInEntry(tester, find.textContaining('仪器归位'));
    expect(find.textContaining('仪器归位'), findsWidgets);
    await findInEntry(tester, find.textContaining('实验台 给试管里的液体加热'));
    // 第一个匹配是「推荐下一步：…」的说明文字，点的是后面的入口卡。
    await tester.tap(find.textContaining('实验台 给试管里的液体加热').last);
    await tester.pumpAndSettle();
    expect(find.byType(LabBenchPage), findsOneWidget);
  });
}
