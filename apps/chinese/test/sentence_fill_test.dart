import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/sentence_fill_adapter.dart';
import 'package:lelexue_chinese/domain/sentence_fill_session.dart';
import 'package:lelexue_chinese/ui/sentence_fill_page.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart' show SettlementPanel;

Map<String, dynamic> loadRaw() =>
    jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
        as Map<String, dynamic>;

ChineseUnitData loadData() => ChineseUnitData.fromJson(loadRaw());

void main() {
  group('适配层 buildSentenceFillConfig', () {
    test('题数与 JSON 一致，每题答案在候选词中且与 answerIndex 对应', () {
      final data = loadData();
      final raw =
          (loadRaw()['stepSentenceFill'] as Map<String, dynamic>)['questions']
              as List;
      final config = buildSentenceFillConfig(data, (_) {});
      expect(config.questions.length, raw.length);
      for (var i = 0; i < raw.length; i++) {
        final q = config.questions[i];
        final rawQ = raw[i] as Map<String, dynamic>;
        final words = (rawQ['options'] as List).cast<String>();
        expect(q.id, rawQ['id']);
        expect(q.sentence, contains('___'));
        // CH-112：选项按题 id 固定洗牌，只比较集合。
        expect(
          q.options.map((o) => o.prompt).toList()..sort(),
          [...words]..sort(),
        );
        expect(q.answer.prompt, words[rawQ['answerIndex'] as int]);
      }
    });

    test('举一反三：题目可解析，答案与 answerIndex 对应，句子含空缺', () {
      final data = loadData();
      final raw =
          (loadRaw()['stepTransfer'] as Map<String, dynamic>)['questions']
              as List;
      expect(data.transferFills.length, raw.length);
      final config = buildTransferConfig(data, (_) {});
      for (var i = 0; i < raw.length; i++) {
        final rawQ = raw[i] as Map<String, dynamic>;
        final words = (rawQ['options'] as List).cast<String>();
        expect(config.questions[i].id, rawQ['id']);
        expect(config.questions[i].sentence, contains('___'));
        expect(
          config.questions[i].answer.prompt,
          words[rawQ['answerIndex'] as int],
        );
      }
    });

    test('缺少 stepSentenceFill 时为空列表，不影响其他字段', () {
      final raw = loadRaw()..remove('stepSentenceFill');
      final data = ChineseUnitData.fromJson(raw);
      expect(data.sentenceFills, isEmpty);
      expect(data.matchPairs, isNotEmpty);
    });

    test('answerIndex 越界时抛出 FormatException', () {
      final raw = loadRaw();
      final qs =
          (raw['stepSentenceFill'] as Map<String, dynamic>)['questions']
              as List;
      (qs.first as Map<String, dynamic>)['answerIndex'] = 9;
      expect(() => ChineseUnitData.fromJson(raw), throwsFormatException);
    });
  });

  group('SentenceFillConfig 校验', () {
    test('句子缺少空缺标记时拒绝', () {
      expect(
        () => SentenceFillConfig(
          questions: const [
            SentenceFillQuestion(
              id: 'x',
              sentence: '没有空缺',
              options: [
                GameItem(id: 'a', prompt: '甲'),
                GameItem(id: 'b', prompt: '乙'),
              ],
              answer: GameItem(id: 'a', prompt: '甲'),
            ),
          ],
          onAnswer: (_) {},
        ),
        throwsArgumentError,
      );
    });
  });

  group('SentenceFillSession', () {
    test('先答错、再答对：留在本题，上报 itemId 为题目 id，进度前进', () {
      final answers = <GameAnswer>[];
      final config = buildSentenceFillConfig(loadData(), answers.add);
      final session = SentenceFillSession(config);
      final q = session.current!;
      final wrongIndex = q.options.indexWhere((o) => o.id != q.answer.id);
      final rightIndex = q.options.indexWhere((o) => o.id == q.answer.id);

      expect(session.pick(wrongIndex), SentenceFillOutcome.wrong);
      expect(session.current, same(q));
      expect(session.solvedCount, 0);

      expect(session.pick(rightIndex), SentenceFillOutcome.correct);
      expect(session.solvedCount, 1);
      expect(answers.map((a) => a.correct), [false, true]);
      expect(answers.map((a) => a.itemId).toSet(), {q.id});
    });

    test('A2：答错点继续后该题移到队尾，答对才算过', () {
      final config = buildSentenceFillConfig(loadData(), (_) {});
      final session = SentenceFillSession(config);
      final q = session.current!;
      session.pick(q.options.indexWhere((o) => o.id != q.answer.id));
      expect(session.wrongPending, isTrue);
      session.continueAfterWrong();
      expect(session.wrongPending, isFalse);
      expect(session.current, isNot(same(q)));
      var guard = 0;
      while (!session.isComplete && guard++ < 500) {
        final c = session.current!;
        session.pick(c.options.indexWhere((o) => o.id == c.answer.id));
      }
      expect(session.isComplete, isTrue);
      expect(session.solvedCount, session.total);
    });

    test('全部答对后 isComplete，继续点选抛出 StateError', () {
      final config = buildSentenceFillConfig(loadData(), (_) {});
      final session = SentenceFillSession(config);
      while (!session.isComplete) {
        final q = session.current!;
        session.pick(q.options.indexWhere((o) => o.id == q.answer.id));
      }
      expect(session.solvedCount, session.total);
      expect(() => session.pick(0), throwsStateError);
    });

    test('越界的选项序号抛出 RangeError', () {
      final session = SentenceFillSession(
        buildSentenceFillConfig(loadData(), (_) {}),
      );
      expect(() => session.pick(99), throwsRangeError);
    });
  });

  testWidgets('句中选词填空界面：先点错、再点对，提示与进度正确', (tester) async {
    final answers = <GameAnswer>[];
    final config = buildSentenceFillConfig(loadData(), answers.add);
    await tester.pumpWidget(
      MaterialApp(home: SentenceFillPage(config: config)),
    );

    final q = config.questions.first;
    final wrong = q.options.firstWhere((o) => o.id != q.answer.id);
    await tester.tap(find.byKey(ValueKey('sf-option-${wrong.id}')));
    await tester.pump();
    // 答错讲解说出正确答案，并把答案放进空位读一遍整句。
    expect(
      find.textContaining('放在这里不合适。正确的是「${q.answer.prompt}」'),
      findsOneWidget,
    );
    expect(find.textContaining('整句读成：'), findsOneWidget);
    expect(answers.single.correct, isFalse);

    await tester.tap(find.byKey(const ValueKey('feedback-continue')));
    await tester.pump();
    expect(find.byKey(const ValueKey('feedback-continue')), findsNothing);
    final q2 = config.questions[1];
    await tester.tap(find.byKey(ValueKey('sf-option-${q2.answer.id}')));
    await tester.pump();
    expect(find.text('对了！'), findsOneWidget);
    expect(answers.last.correct, isTrue);
    expect(find.text('已完成 1 / ${config.questions.length}'), findsOneWidget);
  });

  testWidgets('CH-201 实测：每道填空题答错后都出讲解，含正确答案与整句', (tester) async {
    final config = buildSentenceFillConfig(loadData(), (_) {});
    await tester.pumpWidget(
      MaterialApp(home: SentenceFillPage(config: config)),
    );
    final q = config.questions.first;
    final wrong = q.options.firstWhere((o) => o.id != q.answer.id);
    await tester.tap(find.byKey(ValueKey('sf-option-${wrong.id}')));
    await tester.pump();
    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '')
        .where((t) => t.contains('正确的是') || t.contains('整句读成'))
        .toList();
    // ignore: avoid_print
    print('填空答错讲解实测：$texts');
    expect(texts, isNotEmpty);
    expect(texts.any((t) => t.contains('「${q.answer.prompt}」')), isTrue);
    expect(texts.any((t) => t.contains('。。')), isFalse);
    expect(find.byKey(const ValueKey('feedback-continue')), findsOneWidget);
    // 点「我知道了」后可继续，不卡住。
    await tester.tap(find.byKey(const ValueKey('feedback-continue')));
    await tester.pump();
    expect(find.byKey(const ValueKey('feedback-continue')), findsNothing);
  });

  testWidgets('连错 2 题后下一题也不提示方法、不框出答案（总监规则：作答前不提示）', (tester) async {
    final config = buildSentenceFillConfig(loadData(), (_) {});
    await tester.pumpWidget(
      MaterialApp(home: SentenceFillPage(config: config)),
    );
    expect(find.byKey(const ValueKey('hint-note')), findsNothing);
    for (var n = 0; n < 2; n++) {
      final q = config.questions[n];
      final wrong = q.options.firstWhere((o) => o.id != q.answer.id);
      await tester.tap(find.byKey(ValueKey('sf-option-${wrong.id}')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('feedback-continue')));
      await tester.pump();
    }
    expect(find.byKey(const ValueKey('hint-note')), findsNothing);
    final q3 = config.questions[2];
    await tester.tap(find.byKey(ValueKey('sf-option-${q3.answer.id}')));
    await tester.pump();
    expect(find.byKey(const ValueKey('hint-note')), findsNothing);
  });

  testWidgets('句中选词填空：全部答对走到统一结算页（CH-139 golden）', (tester) async {
    final config = buildSentenceFillConfig(loadData(), (_) {});
    await tester.pumpWidget(
      MaterialApp(home: SentenceFillPage(config: config)),
    );
    for (final q in config.questions) {
      await tester.tap(find.byKey(ValueKey('sf-option-${q.answer.id}')));
      await tester.pump();
      final next = find.byKey(const ValueKey('feedback-continue'));
      if (next.evaluate().isNotEmpty) {
        await tester.tap(next);
        await tester.pump();
      }
    }
    await tester.pumpAndSettle();
    expect(find.byType(SettlementPanel), findsOneWidget);
    // 全部一次答对：只列错题，没有错题就没有这一栏。
    expect(find.text('这一局的错题'), findsNothing);
    await expectLater(
      find.byType(SettlementPanel),
      matchesGoldenFile('goldens/ch139_sentence_fill_settlement.png'),
    );
  });

  testWidgets('CH-218 选择题答错讲解：说答案与怎么想，不把答案塞进题干读「整句」', (tester) async {
    final a = GameItem(id: 'a', prompt: '联系上下文');
    final b = GameItem(id: 'b', prompt: '只看笔画');
    final config = SentenceFillConfig(
      questions: [
        SentenceFillQuestion(
          id: 'q1',
          sentence: '理解词语的办法是？  ___',
          options: [b, a],
          answer: a,
        ),
      ],
      onAnswer: (_) {},
    );
    await tester.pumpWidget(
      MaterialApp(home: SentenceFillPage(config: config)),
    );
    await tester.tap(find.byKey(const ValueKey('sf-option-b')));
    await tester.pump();
    expect(find.textContaining('「只看笔画」不对。这题的答案是「联系上下文」'), findsOneWidget);
    expect(find.textContaining('整句读成'), findsNothing);
    expect(find.textContaining('想想为什么选它'), findsOneWidget);
  });
}
