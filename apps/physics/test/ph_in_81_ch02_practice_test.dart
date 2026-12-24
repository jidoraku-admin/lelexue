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
}
