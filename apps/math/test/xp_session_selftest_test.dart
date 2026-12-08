import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/xp/xp_effects.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

// MA-07-d 自测：升级特效在会话内的触发与收尾；视觉健康验收（0043）。
final _source = File('assets/data/math-g3-unit01-items.json').readAsStringSync();

Future<void> _pumpEntry(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MathEntry(
        userId: UserId('dev-test'),
        onExit: () {},
        loadUnit01Source: () async => _source,
        playIsland1Intro: false,
        playIsland2Unlock: false,
      ),
    ),
  );
  await tester.tap(find.byKey(const Key('math-unit01')));
  await tester.pumpAndSettle();
}

/// 按题面找到正确选项并答对当前题。
Future<void> _answerCorrect(WidgetTester tester) async {
  final prompt = tester.widget<Text>(find.byKey(const Key('prompt'))).data!;
  final item = parseUnit01Items(_source).firstWhere((e) => e.prompt == prompt);
  await tester.tap(find.byKey(Key('option-${item.answer}')));
  await tester.pump();
}

void main() {
  test('视觉健康（0043）：升级特效 4 秒（≤60 秒）、星点间隔 ≥0.35 秒', () {
    expect(levelUpDuration.inSeconds, lessThanOrEqualTo(60));
    for (var i = 1; i < 6; i++) {
      expect(
        LevelUpPainter.starAppear(i) - LevelUpPainter.starAppear(i - 1),
        greaterThanOrEqualTo(0.35 - 1e-9),
      );
    }
  });

  testWidgets('现状：第 1 单元每个知识点仅 1 题，6 题全对也不发经验、不触发升级', (tester) async {
    await _pumpEntry(tester);
    for (var i = 0; i < 6; i++) {
      await _answerCorrect(tester);
      expect(find.byKey(const Key('xp-gain-text')), findsNothing);
      expect(find.byKey(const Key('levelup-skip')), findsNothing);
      await tester.tap(find.text('下一题'));
      // MA-04-i：下一题前可能先播概念动画，等其播完再继续。
      await tester.pumpAndSettle();
    }
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('等级 1｜经验 0'), findsOneWidget);
  });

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
