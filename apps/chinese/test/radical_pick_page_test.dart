import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/radical_pick_adapter.dart';
import 'package:lelexue_chinese/domain/radical_pick_session.dart';
import 'package:lelexue_chinese/ui/radical_pick_page.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart' show SettlementPanel;

ChineseUnitData loadData() => ChineseUnitData.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  testWidgets('偏旁选字：先点错、再点对，进度加一并上报', (tester) async {
    final answers = <GameAnswer>[];
    final config = buildRadicalPickConfig(
      loadData(),
      answers.add,
      random: Random(3),
    );
    await tester.pumpWidget(MaterialApp(home: RadicalPickPage(config: config)));

    final q = config.questions.first;
    final wrong = q.options.firstWhere((o) => o.id != q.answer.id);
    await tester.tap(find.byKey(ValueKey('option-${wrong.id}')));
    await tester.pump();
    expect(find.text('再看看，这个字不对'), findsOneWidget);
    expect(answers.single.correct, isFalse);

    // A2：答错翻讲解卡，不再直接重选；点「继续」后进下一题。
    expect(find.byKey(const ValueKey('explain-card')), findsOneWidget);
    expect(find.byKey(ValueKey('option-${q.answer.id}')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('feedback-continue')));
    await tester.pump();
    expect(find.byKey(const ValueKey('explain-card')), findsNothing);
    expect(find.text('已完成 0 / ${config.questions.length}'), findsOneWidget);
  });

  testWidgets('字音字形辨认：题上给字义和词语提示，答错说明点的字读什么', (tester) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final data = loadData();
    final first = data.cardStart;
    final config = buildRadicalPickConfig(
      data,
      (_) {},
      random: Random(3),
      clues: {
        for (final c in [data.cardStart, ...data.cardHand])
          c.char: (meaning: '字义${c.char}', words: ['组${c.char}词']),
      },
    );
    await tester.pumpWidget(MaterialApp(home: RadicalPickPage(config: config)));
    final q = config.questions.first;
    expect(find.byKey(const ValueKey('rp-clue')), findsOneWidget);
    expect(find.textContaining('组（ ）词'), findsOneWidget);
    expect(find.textContaining('意思：字义${q.answer.prompt}'), findsOneWidget);
    final wrong = q.options.firstWhere((o) => o.id != q.answer.id);
    await tester.tap(find.byKey(ValueKey('option-${wrong.id}')));
    await tester.pump();
    final text = tester.widget<Text>(
      find.byKey(const ValueKey('explain-text')),
    );
    expect(text.data, contains('你点的「${wrong.prompt}」读'));
    expect(text.data, contains('不读「${q.radical}」'));
    expect(text.data, contains('读「${q.radical}」的字是「${q.answer.prompt}」'));
    expect(first.char, isNotEmpty);
  });

  test('偏旁选字：答错的题排到队尾，答对才算过', () {
    final config = buildRadicalPickConfig(
      loadData(),
      (_) {},
      random: Random(3),
    );
    final session = RadicalPickSession(config, requeueOnWrong: true);
    final first = session.current!;
    final wrong = first.options.indexWhere((o) => o.id != first.answer.id);
    expect(session.pick(wrong), RadicalOutcome.wrong);
    expect(session.current, isNot(same(first)));
    expect(session.solvedCount, 0);
    for (var i = 0; i < config.questions.length - 1; i++) {
      final q = session.current!;
      session.pick(q.options.indexWhere((o) => o.id == q.answer.id));
    }
    expect(session.current, same(first));
    session.pick(first.options.indexWhere((o) => o.id == first.answer.id));
    expect(session.isComplete, isTrue);
  });

  testWidgets('偏旁选字：答完走到共通结算页（CH-139）', (tester) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final config = buildRadicalPickConfig(
      loadData(),
      (_) {},
      random: Random(3),
    );
    await tester.pumpWidget(MaterialApp(home: RadicalPickPage(config: config)));
    for (final q in config.questions) {
      await tester.tap(find.byKey(ValueKey('option-${q.answer.id}')));
      await tester.pump();
    }
    expect(find.byType(SettlementPanel), findsOneWidget);
    // 全部一次答对：结算只列错题，没有错题就不出这一栏。
    expect(find.text('这一局的错题'), findsNothing);
    expect(find.byKey(const ValueKey('restart')), findsNothing);
    await expectLater(
      find.byType(SettlementPanel),
      matchesGoldenFile('goldens/ch139_radical_pick_settlement.png'),
    );
  });
}
