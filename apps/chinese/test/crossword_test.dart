// CH-138 第二阶段：交叉填字会话与页面测试。

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/crossword_session.dart';
import 'package:lelexue_chinese/ui/crossword_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';

void main() {
  test('找十字相交的词对', () {
    final p = pickCrossPair(['春天', '天空', '花开'], 0)!;
    expect(p.across, '春天');
    expect(p.down, '天空');
    expect(p.ai, 1);
    expect(p.di, 0);
    expect(pickCrossPair(['春天', '花开'], 0), isNull);
  });

  test('填对锁定、填错退回、填满结束', () {
    final got = <GameAnswer>[];
    // 春天 横，天空 竖，交叉在「天」；空格：春、空。
    final s = CrosswordSession(
      const CrossPair('春天', '天空', 1, 0),
      got.add,
      order: [0, 1],
    );
    expect(s.blankCount, 2);
    expect(s.selected, 0);
    expect(s.tapBank(1), CrossOutcome.bounced);
    expect(s.tapBank(0), CrossOutcome.filled);
    expect(s.tapBank(0), CrossOutcome.ignored);
    expect(s.tapBank(1), CrossOutcome.filled);
    expect(s.isDone, isTrue);
    expect(got.map((a) => a.correct), [false, true, true]);
  });

  testWidgets('页面：填完到结算页', (tester) async {
    final got = <GameAnswer>[];
    await tester.pumpWidget(
      MaterialApp(
        home: CrosswordPage(words: const ['春天', '天空'], onAnswer: got.add),
      ),
    );
    for (final c in ['春', '空']) {
      final b = find.ancestor(
        of: find.text(c),
        matching: find.byType(GestureDetector),
      );
      await tester.tap(b.last);
      await tester.pump();
    }
    expect(find.byKey(const ValueKey('cross-result')), findsOneWidget);
    expect(got.where((a) => a.correct).length, 2);
  });

  testWidgets('结算页：点词展开课本解析', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CrosswordPage(
          words: const ['春天', '天空'],
          onAnswer: (_) {},
          explanations: const {'春天': '「春天」是四季之一。'},
        ),
      ),
    );
    for (final c in ['春', '空']) {
      await tester.tap(
        find
            .ancestor(of: find.text(c), matching: find.byType(GestureDetector))
            .last,
      );
      await tester.pump();
    }
    await tester.tap(find.byKey(const ValueKey('cross-learned-春天')));
    await tester.pump();
    expect(find.text('「春天」是四季之一。'), findsOneWidget);
  });
}
