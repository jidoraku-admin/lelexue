import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/level_page.dart';
import 'package:material_ui/material_ui.dart';

// 答对自动进下一题（EN-T-244，设计 §5 A3）。
Level level() => Level(
  id: 'l1',
  stage: Stage.sentence,
  title: '测试关',
  passRate: 0.5,
  questions: [
    for (var i = 1; i <= 3; i++)
      Question(
        id: 'q$i',
        prompt: '题 $i',
        options: const ['对', '错'],
        answer: 0,
        explanation: '第一项',
      ),
  ],
);

Future<void> open(WidgetTester t, {Duration? delay}) async {
  final store = const ProgressStore(unitCode: 'unit1');
  await t.pumpWidget(
    MaterialApp(
      home: LevelPage(
        level: level(),
        progress: Progress(),
        store: store,
        autoAdvanceDelay: delay,
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SpeechPlayer.enabled = false;

  testWidgets('答对约 0.8 秒后自动进下一题，无需点击', (t) async {
    await open(t, delay: const Duration(milliseconds: 800));
    await t.tap(find.byKey(const ValueKey('option-0')));
    await t.pump();
    expect(find.text('第 1 / 3 题'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 900));
    expect(find.text('第 2 / 3 题'), findsOneWidget);
  });

  testWidgets('答错不自动前进', (t) async {
    await open(t, delay: const Duration(milliseconds: 800));
    await t.tap(find.byKey(const ValueKey('option-1')));
    await t.pump(const Duration(seconds: 3));
    expect(find.text('第 1 / 3 题'), findsOneWidget);
  });

  testWidgets('delay 为 null 时不自动前进，点「下一题」才进', (t) async {
    await open(t);
    await t.tap(find.byKey(const ValueKey('option-0')));
    await t.pump(const Duration(seconds: 3));
    expect(find.text('第 1 / 3 题'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('next')));
    await t.pump();
    expect(find.text('第 2 / 3 题'), findsOneWidget);
  });

  testWidgets('点「下一题」后不会被定时器再跳一题', (t) async {
    await open(t, delay: const Duration(milliseconds: 800));
    await t.tap(find.byKey(const ValueKey('option-0')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('next')));
    await t.pump(const Duration(seconds: 2));
    expect(find.text('第 2 / 3 题'), findsOneWidget);
  });
}
