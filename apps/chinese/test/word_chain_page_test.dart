import 'package:lelexue_chinese/data/asset_paths.dart';

import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'toc_fixture.dart';

import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:lelexue_chinese/ui/word_chain_page.dart';
import 'package:lelexue_chinese/ui/word_road_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';

// CH-07-b：词语接龙界面与会话（框架出牌）。
List<WordChainRound> load() => parseWordChainRounds(
  jsonDecode(
    File('$testVolumeDir/chinese-unit1-wordchain-items.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>,
);

Finder card(String id) => find.byKey(ValueKey('chain-card-$id'));

void main() {
  test('资源与 docs/data 同源（逐字节一致）', () {
    expect(
      File('$testVolumeDir/chinese-unit1-wordchain-items.json')
          .readAsStringSync(),
      File(
        '$testDocsDataDir/chinese-$defaultChineseVolume-unit1-wordchain-items.json',
      ).readAsStringSync(),
    );
  });

  test('解析 3 题，每题至少有一张可接的牌', () {
    final rounds = load();
    expect(rounds.length, 3);
    for (final r in rounds) {
      expect(r.linkCount, greaterThan(0));
    }
  });

  test('会话：接错记错不出牌，接完可接的牌即结束', () {
    final answers = <GameAnswer>[];
    final r = load().first;
    final s = WordChainSession(r, answers.add);
    final wrong = r.hand.indexWhere((c) => c.key != r.start.key);
    expect(s.play(wrong), isFalse);
    expect(s.mistakes, 1);
    expect(s.hand.length, r.hand.length);
    while (!s.finished) {
      final i = s.hand.indexWhere((c) => c.attribute == s.top.attribute);
      expect(s.play(i), isTrue);
    }
    expect(s.hand.length, r.hand.length - r.linkCount);
    expect(s.play(0), isFalse);
    expect(answers.where((a) => a.correct).length, r.linkCount);
    expect(answers.where((a) => !a.correct).length, 1);
  });

  test('解析：keys 与 options 数量不一致时抛出 FormatException', () {
    expect(
      () => parseWordChainRounds({
        'items': [
          {
            'id': 'x',
            'options': [
              {'text': '热情'},
            ],
            'params': {
              'chain': {'startWord': '热闹', 'startKey': '热', 'keys': []},
            },
          },
        ],
      }),
      throwsFormatException,
    );
  });

  testWidgets('入口：点词语接龙按钮进入接龙界面', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final data = ChineseUnitData.fromJson(
      jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          tocLoader: testTocLoader,
          userId: UserId('u-chain-1'),
          subject: SubjectCode.chinese,
          onExit: () {},
          loader: () async => data,
          wordChainLoader: () async => load(),
          unitLearnLoader: (_) async => null,
        ),
      ),
    );
    await tester.pumpAndSettle();
    // 单元页顶部有「看故事」卡片时，第 1 课可能在首屏之下：先滚到再点。
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('lesson-1')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('lesson-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('step-wordchain')));
    await tester.pumpAndSettle();
    expect(find.byType(WordRoadPage), findsOneWidget);
  });

  testWidgets('界面：接对、接错反馈，完成后进入下一题', (tester) async {
    final answers = <GameAnswer>[];
    final rounds = load();
    await tester.pumpWidget(
      MaterialApp(
        home: WordChainPage(rounds: rounds, onAnswer: answers.add),
      ),
    );
    final r = rounds.first;
    final bad = r.hand.firstWhere((c) => c.key != r.start.key);
    await tester.tap(card(bad.id));
    await tester.pump();
    expect(find.textContaining('先看讲解'), findsOneWidget);
    expect(find.text('接错 1 次'), findsOneWidget);
    expect(find.byKey(const ValueKey('chain-continue')), findsOneWidget);
    // A2：等待「继续」时手牌禁用。
    final good = r.hand.firstWhere((c) => c.key == r.start.key);
    await tester.tap(card(good.id), warnIfMissed: false);
    await tester.pump();
    expect(answers.length, 1);
    // 点继续：该题移到队尾，下一题上来。
    // 讲解框在题卡下面，随内容滚动：先滚到再点。
    await tester.ensureVisible(find.byKey(const Key('feedback-continue')));
    await tester.tap(find.byKey(const Key('feedback-continue')));
    await tester.pump();
    expect(find.byKey(const ValueKey('chain-continue')), findsNothing);
    final r2 = rounds[1];
    expect(find.textContaining('接龙字「${r2.start.key}」'), findsOneWidget);
    for (final c in r2.hand.where((c) => c.key == r2.start.key)) {
      await tester.ensureVisible(card(c.id));
      await tester.tap(card(c.id));
      await tester.pump();
    }
    expect(find.text('接上了！'), findsOneWidget);
    expect(find.byKey(const ValueKey('chain-done')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('chain-next')));
    await tester.tap(find.byKey(const ValueKey('chain-next')));
    await tester.pump();
    expect(find.text('第 2 / 3 题'), findsOneWidget);
  });

  testWidgets('A3：接完一题稍停后自动进下一题，不必点按钮', (tester) async {
    final rounds = load();
    await tester.pumpWidget(
      MaterialApp(
        home: WordChainPage(rounds: rounds, onAnswer: (_) {}),
      ),
    );
    final r = rounds.first;
    for (final c in r.hand.where((c) => c.key == r.start.key)) {
      await tester.tap(card(c.id));
      await tester.pump();
    }
    expect(find.byKey(const ValueKey('chain-done')), findsOneWidget);
    await tester.pump(autoNextDelayForTest + const Duration(milliseconds: 50));
    expect(find.text('第 2 / 3 题'), findsOneWidget);
    expect(find.byKey(const ValueKey('chain-done')), findsNothing);
  });
}
