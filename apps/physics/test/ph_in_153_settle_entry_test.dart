import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:lelexue_physics/physics_settlement.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/lesson_lamps.dart';

import 'support/unlocked_storage.dart';

// PH-IN-153：量具读数台等玩法打完进统一结算页，并上报掌握事件与进度。
import 'support/gauge_play.dart';

void main() {
  testWidgets('从科目入口打完量具读数台：发出 mastery 事件', (tester) async {
    tester.view.physicalSize = const Size(390, 4000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final sent = <Map<String, Object?>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          expandPractice: true,
          userId: UserId('test-student'),
          storage: unlockedPhysicsStorage(UserId('test-student')),
          subject: SubjectCode.physics,
          onExit: () {},
          learnData: Future.value(const {}),
          masterySender: (p) async => sent.add(p),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final entry = find.byKey(const Key('entry-ch01-gauge'));
    await tester.scrollUntilVisible(entry, 200);
    await tester.ensureVisible(entry);
    await tester.pump();
    await tester.tap(entry);
    for (
      var i = 0;
      i < 100 && find.byKey(const Key('t3-ruler')).evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump(const Duration(milliseconds: 600));
    }
    await playGauge(tester);
    expect(find.byType(PhysicsSettlement), findsOneWidget);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    expect(sent, isNotEmpty);
    expect(sent.first['subject'], 'physics');
    expect(sent.first['knowledgePointId'], matches(RegExp(r'^physics\.g8\.v1\.u\d{2}\.k\d{3}$')));
    // PH-IN-155：本地模拟服务端校验，每条上报的知识点 id 都须被接受（否则服务端回 400）。
    for (final p in sent) {
      expect(
        isServerAcceptableKnowledgePointId(p['knowledgePointId']! as String),
        isTrue,
        reason: '${p['knowledgePointId']}',
      );
    }
  });
}
