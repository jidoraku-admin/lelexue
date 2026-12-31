import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:shared/core/core.dart';

import 'support/unlocked_storage.dart';

// PH-IN-81：第二章第 1、2 节补「练」入口（声音调音台）。
void main() {
  testWidgets('第二章第 2 节有声音调音台练习入口且能打开', (tester) async {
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

    final entry = find.byKey(const Key('entry-ch02-pitch-console-l2'));
    await tester.scrollUntilVisible(entry, 200);
    await tester.tap(entry);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('entry-ch02-pitch-console-l2')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('第二章第 1 节有声音调音台练习入口且能打开', (tester) async {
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

    final entry = find.byKey(const Key('entry-ch02-pitch-console-l1'));
    await tester.scrollUntilVisible(entry, 200);
    await tester.tap(entry);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('entry-ch02-pitch-console-l1')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  // 决定 0094：第 1、2 节「练」入口截图（390 宽，滚到第 1 节入口处）。
  testWidgets('第二章第 1、2 节练习入口（golden 截图）', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 800 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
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
    final entry = find.byKey(const Key('entry-ch02-pitch-console-l1'));
    await tester.scrollUntilVisible(entry, 200);
    await tester.ensureVisible(entry); // 左栏整列一次建好，再滚到该入口
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_ch02_practice_entry.png'),
    );
  });
}
