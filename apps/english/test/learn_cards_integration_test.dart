import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/knowledge_points.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/main.dart';
import 'package:lelexue_english/ui/error_explanation_card.dart';
import 'package:lelexue_english/domain/read_along.dart';
import 'package:lelexue_english/ui/level_page.dart';
import 'package:lelexue_english/ui/read_along_page.dart';
import 'package:lelexue_english/ui/vocab_card_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 讲解卡接入测试（EN-T-208）：main.dart → 单元地图 → 讲解卡页；关卡答错出现错因卡。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SpeechPlayer.enabled = false;

  setUpAll(() {
    for (final ch in [
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
      'xyz.luan/audioplayers',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler(ch, (message) async => null);
    }
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final key = utf8.decode(message!.buffer.asUint8List());
          final file = File(key);
          if (!file.existsSync()) return null;
          return ByteData.sublistView(file.readAsBytesSync());
        });
  });

  setUp(() {
    rootBundle.clear();
    SharedPreferences.setMockInitialValues({
      'english.firstExperience.done.v1': true,
    });
  });

  Future<void> pumpUntil(WidgetTester t, Finder f) async {
    for (var i = 0; i < 100 && f.evaluate().isEmpty; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('从 main.dart 进入 Unit 1 地图可打开讲解卡页', (t) async {
    await t.pumpWidget(const LelexueEnglishApp());
    await pumpUntil(t, find.text('Unit 1 Making friends'));
    await t.ensureVisible(find.text('Unit 1 Making friends'));
    await t.pump();
    await t.tap(find.text('Unit 1 Making friends'));
    await t.pumpAndSettle(const Duration(seconds: 1));
    await t.scrollUntilVisible(
      find.byKey(const ValueKey<String>('open-unit-overview')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await t.ensureVisible(
      find.byKey(const ValueKey<String>('open-unit-overview')),
    );
    await t.pump();
    await t.tap(find.byKey(const ValueKey<String>('open-unit-overview')));
    await pumpUntil(t, find.byKey(const ValueKey<String>('unit-menu')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey<String>('unit-menu')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey<String>('unit-menu-learn-cards')));
    await t.pumpAndSettle();
    expect(find.byType(VocabCardView), findsWidgets);
    expect(find.byKey(const Key('learn-cards-list')), findsOneWidget);
  });

  testWidgets('关卡答错显示错因讲解卡', (t) async {
    const level = Level(
      id: 'w1',
      stage: Stage.word,
      title: '认词关 1',
      passRate: 0.8,
      questions: [
        Question(
          id: 'q1',
          prompt: 'hello',
          options: ['你好', '再见'],
          answer: 0,
          explanation: 'hello 是你好',
        ),
      ],
    );
    await t.pumpWidget(
      MaterialApp(
        home: LevelPage(
          level: level,
          progress: Progress(),
          store: const ProgressStore(unitCode: 'Unit 1'),
          knowledgePoints: const <KnowledgePoint>[],
        ),
      ),
    );
    await t.tap(find.byKey(const ValueKey('option-1')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(ErrorExplanationCard), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('关卡答错先指出本题知识点（15.1 即时反馈）', (t) async {
    const level = Level(
      id: 's1',
      stage: Stage.sentence,
      title: '句型关',
      passRate: 0.8,
      questions: [
        Question(
          id: 'q1',
          prompt: '— Hello! — ___',
          options: ['Hello!', 'Goodbye!'],
          answer: 0,
          explanation: '别人打招呼时回应 Hello!',
          knowledgePointId: 'k001',
        ),
      ],
    );
    await t.pumpWidget(
      MaterialApp(
        home: LevelPage(
          level: level,
          progress: Progress(),
          store: const ProgressStore(unitCode: 'Unit 1'),
          knowledgePoints: const <KnowledgePoint>[
            KnowledgePoint(id: 'k001', name: '打招呼', pattern: 'Hello! / Hi!'),
          ],
        ),
      ),
    );
    await t.tap(find.byKey(const ValueKey('option-1')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('这里考的是「打招呼」：Hello! / Hi!'), findsOneWidget);
    expect(find.text('别人打招呼时回应 Hello!'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('讲解卡页进入跟读：无麦克风权限时提示且不影响学习', (t) async {
    await t.pumpWidget(const LelexueEnglishApp());
    await pumpUntil(t, find.text('Unit 1 Making friends'));
    await t.ensureVisible(find.text('Unit 1 Making friends'));
    await t.pump();
    await t.tap(find.text('Unit 1 Making friends'));
    await t.pumpAndSettle(const Duration(seconds: 1));
    await t.scrollUntilVisible(
      find.byKey(const ValueKey<String>('open-unit-overview')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await t.ensureVisible(
      find.byKey(const ValueKey<String>('open-unit-overview')),
    );
    await t.pump();
    await t.tap(find.byKey(const ValueKey<String>('open-unit-overview')));
    await pumpUntil(t, find.byKey(const ValueKey<String>('unit-menu')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey<String>('unit-menu')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey<String>('unit-menu-learn-cards')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('read-along-entry')));
    await t.pumpAndSettle();
    expect(find.byType(ReadAlongPage), findsOneWidget);
    await t.tap(find.byKey(const Key('read-along-record')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('read-along-notice')), findsOneWidget);
  });

  testWidgets('跟读流程：录音、回放、自检后结束', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: ReadAlongPage(words: ['hi'], recorder: _FakeRecorder()),
      ),
    );
    for (final k in [
      'read-along-record',
      'read-along-stop',
      'read-along-playback',
      'read-along-ok',
    ]) {
      await t.tap(find.byKey(Key(k)));
      await t.pumpAndSettle();
    }
    expect(find.byKey(const Key('read-along-done')), findsOneWidget);
  });
}

class _FakeRecorder implements Recorder {
  const _FakeRecorder();
  @override
  Future<MicPermission> requestPermission() async => MicPermission.granted;
  @override
  Future<void> start() async {}
  @override
  Future<String> stop() async => '/tmp/x';
  @override
  Future<void> play(String path) async {}
  @override
  Future<void> discard(String path) async {}
}
