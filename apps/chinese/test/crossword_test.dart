// CH-138 第二阶段：交叉填字会话与页面测试。

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/crossword_session.dart';
import 'package:lelexue_chinese/ui/crossword_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart' show SettlementPanel;

void main() {
  test('一局三组词对互不重复，共 6 个词各有线索（CH-140）', () {
    final ps = pickCrossPairs(['春天', '天空', '花开', '开心', '心情', '情人'], 0);
    expect(ps.length, 3);
    final ws = <String>{};
    for (final p in ps) {
      ws
        ..add(p.across)
        ..add(p.down);
    }
    expect(ws.length, 6);
  });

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

  testWidgets('页面：横竖各有线索，解析里的词被遮住（CH-137）', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CrosswordPage(
          words: const ['春天', '天空'],
          onAnswer: (_) {},
          explanations: const {'春天': '春天是四季之首。'},
        ),
      ),
    );
    final a = tester
        .widget<Text>(find.byKey(const ValueKey('cross-clue-across')))
        .data!;
    expect(a.startsWith('横：'), isTrue);
    expect(a.contains('春天'), isFalse);
    expect(find.byKey(const ValueKey('cross-clue-down')), findsOneWidget);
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

  testWidgets('结算页：填错一次用共通结算页，点词看解析，再玩/回到课，附 golden（CH-139）', (tester) async {
    await tester.binding.setSurfaceSize(const Size(480, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: CrosswordPage(
          words: const ['春天', '天空'],
          onAnswer: (_) {},
          explanations: const {'春天': '「春天」是四季之一。'},
        ),
      ),
    );
    Finder bank(String c) => find
        .ancestor(of: find.text(c), matching: find.byType(GestureDetector))
        .last;
    // 先点错一次（空格是「春」，点「空」）。
    await tester.tap(bank('空'));
    await tester.pump();
    for (final c in ['春', '空']) {
      await tester.tap(bank(c));
      await tester.pump();
    }
    expect(find.byType(SettlementPanel), findsOneWidget);
    expect(find.text('一次答对 1 / 2 题'), findsOneWidget);
    expect(find.text('别灰心，再来一次'), findsNothing); // CH-198：做完一组传 completed: true
    await expectLater(
      find.byType(SettlementPanel),
      matchesGoldenFile('goldens/ch139_crossword_settlement.png'),
    );
    expect(find.text('再玩一组'), findsOneWidget);
    expect(find.text('回到课'), findsOneWidget);
    await tester.tap(find.text('春天'));
    await tester.pump();
    expect(find.text('「春天」是四季之一。'), findsOneWidget);
  });

  testWidgets('CH-144：点错后提示出现，字块 y 不变', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CrosswordPage(words: const ['春天里', '天空中'], onAnswer: (_) {}),
      ),
    );
    Finder bank(String c) => find
        .ancestor(of: find.text(c), matching: find.byType(GestureDetector))
        .last;
    // 先填对一个（引导消失、无提示），记下剩余字块 y；再点错，提示出现后 y 不变。
    await tester.tap(bank('春'));
    await tester.pump();
    expect(find.byKey(const ValueKey('cross-bounce')), findsNothing);
    final y1 = tester.getTopLeft(bank('空')).dy;
    await tester.tap(bank('空'));
    await tester.pump();
    expect(find.byKey(const ValueKey('cross-bounce')), findsOneWidget);
    expect(tester.getTopLeft(bank('里')).dy, y1);
  });
}
