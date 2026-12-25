// CH-138 第一阶段：碎片拼词会话与页面测试。

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/audio/frag_sfx.dart';
import 'package:lelexue_chinese/domain/fragment_word_session.dart';
import 'package:lelexue_chinese/domain/word_chain_rule.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/ui/fragment_word_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart' show SettlementPanel;

void main() {
  batch3Tests();
  FragSfxPlayer.enabled = false;

  test('音效：结果对应、文件存在且短于 1 秒', () {
    expect(fragSfxFor(FragmentOutcome.picked), FragSfx.pick);
    expect(fragSfxFor(FragmentOutcome.struck), FragSfx.struck);
    expect(fragSfxFor(FragmentOutcome.bounced), FragSfx.bounce);
    expect(fragSfxFor(FragmentOutcome.ignored), isNull);
    for (final f in kFragSfxAssets.values) {
      final len = File(f).lengthSync();
      expect(len, greaterThan(1000), reason: f);
      // 22.05kHz 16 位单声道，1 秒约 44100 字节。
      expect(len, lessThan(44100 + 44), reason: f);
    }
  });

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
    expect(pickFragmentWords(all, 0), ['春天', '花开', '山水', '大地', '白云']);
    expect(pickFragmentWords(all, 1).length, 5);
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

  testWidgets('页面：拼完到结算页列出词，附 golden（CH-139）', (tester) async {
    await tester.binding.setSurfaceSize(const Size(480, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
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
    expect(find.byType(SettlementPanel), findsOneWidget);
    await expectLater(
      find.byType(SettlementPanel),
      matchesGoldenFile('goldens/ch139_fragment_settlement.png'),
    );
    expect(find.text('再玩一组'), findsOneWidget);
    expect(find.text('回到课'), findsOneWidget);
    expect(got.where((a) => a.correct).length, 2);
  });

  testWidgets('结算页：点词展开课本解析', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FragmentWordPage(
          words: const ['春天', '花开'],
          onAnswer: (_) {},
          explanations: const {'春天': '「春天」是四季之一。'},
        ),
      ),
    );
    for (final c in ['春', '天', '花', '开']) {
      await tester.tap(
        find
            .ancestor(of: find.text(c), matching: find.byType(GestureDetector))
            .first,
      );
      await tester.pump();
    }
    expect(find.text('「春天」是四季之一。'), findsNothing);
    await tester.tap(find.text('春天'));
    await tester.pump();
    expect(find.text('「春天」是四季之一。'), findsOneWidget);
    await tester.ensureVisible(find.text('花开'));
    await tester.tap(find.text('花开'));
    await tester.pump();
    expect(find.text('「花开」是本单元课本里的词语。'), findsOneWidget);
  });

  test('explanationsFromRounds 取提到该词的第一条解析', () {
    const w = WordCard(id: 'a', word: '炎热', key: '热');
    final r = WordChainRound(
      id: 'x',
      start: const WordCard(id: 's', word: '热闹', key: '热'),
      hand: const [w],
      explanation: '「炎热」含有「热」字，可以接在「热闹」后面。',
    );
    final m = explanationsFromRounds([r]);
    expect(m['炎热'], contains('含有'));
    expect(m['热闹'], contains('后面'));
  });
}

void batch3Tests() {
  test('CH-170：挑出的词之间没有相同的字（词够多时）', () {
    final all = ['热闹', '炎热', '风笛', '汽笛', '学校', '课文', '读书', '朗读'];
    for (var r = 0; r < 4; r++) {
      final picked = pickFragmentWords(all, r);
      final chars = picked.expand((w) => w.runes).toList();
      expect(chars.toSet().length, chars.length, reason: '第 $r 轮 $picked');
    }
  });

  test('CH-170：词不多时去掉与别的词重复字的那个词，仍留 3 个以上', () {
    final picked = pickFragmentWords(['热闹', '炎热', '风笛', '学校', '课文'], 0);
    final chars = picked.expand((w) => w.runes).toList();
    expect(chars.toSet().length, chars.length);
    expect(picked.length, greaterThanOrEqualTo(3));
  });
}
