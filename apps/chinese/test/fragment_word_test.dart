// CH-138 第一阶段：碎片拼词会话与页面测试。

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/fragment_word_session.dart';
import 'package:lelexue_chinese/ui/fragment_word_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';

void main() {
  test('拼对划掉、拼错退回、全拼完结束', () {
    final got = <GameAnswer>[];
    // 碎片：春 天 花 开；展示顺序即原序。
    final s = FragmentWordSession(['春天', '花开'], got.add, order: [0, 1, 2, 3]);
    expect(s.tap(0), FragmentOutcome.picked);
    expect(s.tap(2), FragmentOutcome.bounced); // 春花不成词
    expect(s.picked, isEmpty);
    expect(s.tap(0), FragmentOutcome.picked);
    expect(s.tap(1), FragmentOutcome.struck);
    expect(s.isStruck('春天'), isTrue);
    expect(s.tap(0), FragmentOutcome.ignored); // 已用掉
    s.tap(2);
    s.tap(3);
    expect(s.isDone, isTrue);
    expect(got.map((a) => a.correct), [false, true, true]);
  });

  test('换组与不足时取全部', () {
    final all = ['春天', '花开', '山水', '大地', '白云'];
    expect(pickFragmentWords(all, 0), ['春天', '花开', '山水', '大地']);
    expect(pickFragmentWords(all, 1).length, 4);
    expect(pickFragmentWords(['春天'], 3), ['春天']);
  });

  testWidgets('页面：手指引导在第一次点击后撤掉', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FragmentWordPage(words: const ['春天', '花开'], onAnswer: (_) {}),
      ),
    );
    expect(find.byKey(const ValueKey('tap-guide')), findsOneWidget);
    final piece = find.ancestor(
      of: find.text('春'),
      matching: find.byType(GestureDetector),
    );
    await tester.tap(piece.first);
    await tester.pump();
    expect(find.byKey(const ValueKey('tap-guide')), findsNothing);
  });

  testWidgets('页面：拼完到结算页列出词', (tester) async {
    final got = <GameAnswer>[];
    await tester.pumpWidget(
      MaterialApp(
        home: FragmentWordPage(words: const ['春天', '花开'], onAnswer: got.add),
      ),
    );
    expect(find.byKey(const ValueKey('frag-target-春天')), findsOneWidget);
    for (final c in ['春', '天', '花', '开']) {
      final piece = find.ancestor(
        of: find.text(c),
        matching: find.byType(GestureDetector),
      );
      await tester.tap(piece.first);
      await tester.pump();
    }
    expect(find.byKey(const ValueKey('frag-result')), findsOneWidget);
    expect(find.byKey(const ValueKey('frag-again')), findsOneWidget);
    expect(got.where((a) => a.correct).length, 2);
  });
}
