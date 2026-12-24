import 'back_helper.dart';

import 'package:lelexue_math/unit01/unit01_loader.dart';

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/xp/xp_effects.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'lesson_nav.dart';

// MA-07-d 自测：升级特效在会话内的触发与收尾；视觉健康验收（0043）。
final _source = File('assets/pep/g3a/data/math-g3-unit01-items.json')
    .readAsStringSync();

Future<void> _pumpEntry(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MathEntry(
        userId: UserId('dev-test'),
        onExit: () {},
        loadUnit01Source: () async => _source,
        // 旧练习测试不走「先学后练」：学习数据置空。
        loadAsset: (f) async => f.startsWith('assets/pep/g3a/learn/')
            ? '{"lessons":[]}'
            : File(f).readAsStringSync(),
        playIsland1Intro: false,
        playIsland2Unlock: false,
      ),
    ),
  );
  await tester.tap(find.byKey(const Key('math-unit01')));
  await tester.pumpAndSettle();
  await enterLessonStep(tester, 1, 1);
}

/// 按题面找到正确选项并答对当前题。
Future<void> _answerCorrect(WidgetTester tester) async {
  final prompt = tester.widget<Text>(find.byKey(const Key('prompt'))).data!;
  final item = parseUnit01Items(_source).firstWhere((e) => e.prompt == prompt);
  await tester.tap(find.byKey(Key('option-${item.answer}')));
  await tester.pump();
}

void main() {
  mathAutoAdvanceDelay = null; // 测试手动点「下一题」（MA-46-b）
  mathGroupSize = null; // 测试一次做完全部题（MA-46-b 分组）
  test('视觉健康（0043）：升级特效 4 秒（≤60 秒）、星点间隔 ≥0.35 秒', () {
    expect(levelUpDuration.inSeconds, lessThanOrEqualTo(60));
    for (var i = 1; i < 6; i++) {
      expect(
        LevelUpPainter.starAppear(i) - LevelUpPainter.starAppear(i - 1),
        greaterThanOrEqualTo(0.35 - 1e-9),
      );
    }
  });

  testWidgets(
    'MA-07-e：20 题全对，每点第 5 题掌握并发经验，升到 2 级（每级 30；MA-69 后第 1 单元 4 个知识点）',
    (tester) async {
      await _pumpEntry(tester);
      var levelUps = 0;
      for (var i = 0; i < 20; i++) {
        await _answerCorrect(tester);
        final mastered = (i + 1) % 5 == 0;
        // 第 15 题升级（等级 1→2）；经验提示叠在升级页之上。
        final levelUp = i + 1 == 15;
        expect(
          find.byKey(const Key('xp-gain-text')),
          mastered ? findsOneWidget : findsNothing,
          reason: '第 ${i + 1} 题',
        );
        if (levelUp) await tester.pump(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('levelup-skip')),
          levelUp ? findsOneWidget : findsNothing,
          reason: '第 ${i + 1} 题',
        );
        if (find.byKey(const Key('levelup-skip')).evaluate().isNotEmpty) {
          levelUps++;
          await tester.tap(find.byKey(const Key('levelup-skip')));
          await tester.pumpAndSettle();
        }
        await tapNext(tester);
        // MA-04-i：下一题前可能先播概念动画，等其播完再继续。
        await tester.pumpAndSettle();
        // MA-43-c：第 1 单元分 3 课（5、10、5 题）；每课做完回到课列表，再进下一课。
        final lessonDone = {5: 2, 15: 3, 20: 0}[i + 1];
        if (lessonDone != null) {
          await goBack(tester);
          await tester.pumpAndSettle();
          await goBack(tester);
          await tester.pumpAndSettle();
          if (lessonDone > 0) await enterLessonStep(tester, 1, lessonDone);
        }
      }
      expect(levelUps, 1);
      await goBack(tester);
      await tester.pumpAndSettle();
      expect(find.text('等级 2｜经验 40'), findsOneWidget);
    },
  );

  testWidgets('升级特效叠在原页面上：跳过后回到原页面，只回调一次', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              key: const Key('host'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => LevelUpPage(
                    level: 2,
                    onDone: () {
                      done++;
                      Navigator.of(context).pop();
                    },
                  ),
                ),
              ),
              child: const Text('原页面'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('host')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('levelup-skip')), findsOneWidget);
    await tester.tap(find.byKey(const Key('levelup-skip')));
    await tester.pumpAndSettle();
    expect(done, 1);
    expect(find.text('原页面'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(done, 1);
  });
}
