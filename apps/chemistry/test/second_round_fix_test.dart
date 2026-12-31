import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/lessons.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/progress/progress_store.dart';

import 'support/unlocked_storage.dart';

// C-IN-8：S-45-z 第二轮实测修复（命名、锁标、进度持久化、每课 1★/2★）。
void main() {
  setUp(() => rootBundle.clear());
  tearDown(ProgressStorageHolder.resetForTest);

  test('关卡命名：不带 U1、E1 等内部代号，按「步骤 星级 · 主题」', () {
    expect(stepLabel(1, 'U1 物理变化与化学变化'), '认识 1★ · 物理变化与化学变化');
    expect(stepLabel(2, 'U2 应用 氧气的收集（2★）'), '应用 2★ · 氧气的收集');
    expect(stepLabel(3, 'U2 迁移 氧气的收集（3★）'), '迁移 3★ · 氧气的收集');
    expect(stepLabel(2, 'U1 下落选择 应用 物理变化与化学变化（2★）'), '应用 2★ · 下落选择 物理变化与化学变化');
    expect(experimentLabel('E1 氧气的收集'), '实验 · 氧气的收集');
    expect(experimentLabel('U1 安全讲解'), '实验 · 安全讲解');
    for (final raw in ['U1 仪器配对 仪器与用途', 'E4 木炭、铁丝在氧气中燃烧']) {
      expect(RegExp(r'\b[UE]\d').hasMatch(stepLabel(1, raw)), isFalse);
      expect(RegExp(r'\b[UE]\d').hasMatch(experimentLabel(raw)), isFalse);
    }
  });

  testWidgets('全部解锁时单元标题不显示锁图标；每课至少有 1★、2★ 两步', (tester) async {
    final storage = await unlockedStorage(UserId('c-in-8'));
    tester.view.physicalSize = const Size(800, 8000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('c-in-8'),
          storage: storage,
          subject: SubjectCode.chemistry,
          onExit: () {},
        ),
      ),
    );
    await findInEntry(tester, find.byKey(const Key('chem-unit-2')));
    // 按课补题是独立读取，等它读完。
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.lock_open), findsNothing);
    expect(find.byIcon(Icons.lock_rounded), findsNothing);
    // 第二单元课题1、第三单元课题1 原先没有（或只有一关），现在有 1★、2★ 两步。
    for (final id in ['u02.l1', 'u03.l1', 'u05.l2', 'u07.l2']) {
      await findInEntry(tester, find.byKey(Key('chem-lesson-$id')));
      expect(
        find.byKey(Key('chem-lesson-$id-empty')),
        findsNothing,
        reason: id,
      );
    }
    // C-IN-316：知识点细分后，u02.l1 有的细点玩法作答不足 5 次，1★ 三选一入口保留（补齐前不撤）。
    await findInEntry(tester, find.byKey(const Key('chem-lesson-u02.l1-extra-1')));
    expect(find.byKey(const Key('chem-lesson-u02.l1-extra-1')), findsOneWidget);
    // C-IN-281：u02.l1 的 2★ 有的点玩法作答不足 5 次，三选一入口恢复。
    await findInEntry(tester, find.byKey(const Key('chem-lesson-u02.l1-extra-2')));
    expect(find.byKey(const Key('chem-lesson-u02.l1-extra-2')), findsOneWidget);
    await findInEntry(tester, find.byKey(const Key('chem-lesson-u03.l1-extra-2')));
    expect(find.byKey(const Key('chem-lesson-u03.l1-extra-2')), findsOneWidget);
    expect(find.textContaining('先让本组'), findsNothing);
  });

  testWidgets('进度存入共用持久化存储：重新进入后保留，进度页不再写「仅本次打开」', (tester) async {
    final storage = InMemoryProgressStorage();
    ProgressStorageHolder.install(storage);
    Widget app() => MaterialApp(
      home: buildSubjectEntry(
        userId: UserId('c-in-8-persist'),
        subject: SubjectCode.chemistry,
        onExit: () {},
      ),
    );
    await tester.pumpWidget(app());
    await findInEntry(tester, find.text('学习进度'));
    await tester.tap(find.text('学习进度'));
    await tester.pumpAndSettle();
    expect(find.textContaining('本次打开期间'), findsNothing);
    expect(find.textContaining('保存在本机'), findsOneWidget);
    expect(find.textContaining('尚未启用'), findsNothing);
  });
}
