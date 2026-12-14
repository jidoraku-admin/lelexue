import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/mastery_publisher.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/student_identity.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/english_session.dart';
import 'package:lelexue_english/ui/level_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 星级发布接入作答链路（EN-T-211，WBS 10.4）：关卡结算后，经 MasteryPublisher 发出掌握事件。
Level level() => Level(
  id: 'l1',
  stage: Stage.use,
  title: '测试关',
  passRate: 0.5,
  questions: [
    for (var i = 1; i <= 5; i++)
      Question(
        id: 'q$i',
        prompt: '题 $i',
        options: const ['对', '错'],
        answer: 0,
        explanation: '第一项',
        knowledgePointId: 'english.g3.v1.u01.k001',
      ),
  ],
);

Future<void> play(
  WidgetTester t, {
  required Progress progress,
  required MasteryPublisherSender? sender,
}) async {
  SharedPreferences.setMockInitialValues({});
  await t.pumpWidget(
    MaterialApp(
      home: EnglishSession(
        identity: HubStudentIdentity('stu-001'),
        masterySender: sender,
        child: LevelPage(
          level: level(),
          progress: progress,
          store: const ProgressStore(unitCode: 'Unit 1'),
        ),
      ),
    ),
  );
  for (var i = 0; i < 5; i++) {
    await t.tap(find.byKey(const ValueKey('option-0')));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const ValueKey('next')));
    await t.pump(const Duration(milliseconds: 300));
  }
  await t.pump(const Duration(seconds: 2));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SpeechPlayer.enabled = false;

  testWidgets('有身份与发送函数：结算后发出掌握事件并清空队列', (t) async {
    final sent = <Map<String, Object?>>[];
    final p = Progress();
    await play(t, progress: p, sender: (m) async => sent.add(m));
    expect(p.mastered, isNotEmpty);
    expect(sent, isNotEmpty);
    expect(sent.first['userId'], 'stu-001');
    expect(p.pendingAchievements, isEmpty);
  });

  testWidgets('发送失败：事件留在队列等待重试，不影响结算', (t) async {
    final p = Progress();
    await play(
      t,
      progress: p,
      sender: (m) async => throw StateError('offline'),
    );
    expect(p.stars['l1'], 3);
    expect(p.pendingAchievements, isNotEmpty);
  });

  testWidgets('没有发送函数（未配置）：不发送，事件留在队列', (t) async {
    final p = Progress();
    await play(t, progress: p, sender: null);
    expect(p.pendingAchievements, isNotEmpty);
  });
}
