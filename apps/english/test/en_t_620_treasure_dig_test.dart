import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/listen_choose_question.dart';
import 'package:lelexue_english/domain/treasure_round.dart';
import 'package:lelexue_english/ui/treasure_page.dart';
import 'package:material_ui/material_ui.dart';

// EN-T-620：寻宝配对——同局答案不重复、分片区、挖到后亮出宝物、U1/U4 题库补到 14 题。
String _bank(List<(String, String, String)> qs) => jsonEncode({
  'questions': [
    for (var i = 0; i < qs.length; i++)
      {
        'id': 'q$i',
        'itemType': 'listen_choose',
        'stem': {'text': '听音$i', 'audio': qs[i].$1},
        'options': [
          {'text': qs[i].$2},
          {'text': qs[i].$3},
        ],
        'answer': {'kind': 'choice', 'index': 0},
        'explanation': {'text': '解释$i'},
      },
  ],
});

void main() {
  setUp(() => SpeechPlayer.enabled = false);

  test('同一局里答案相同的题只留一道，不够再补', () {
    final bank = parseListenChooseBank(
      _bank([
        ('white', '白色', '蓝色'),
        ("It's white", '白色', '黑色'),
        ('blue', '蓝色', '红色'),
        ('red', '红色', '蓝色'),
      ]),
    );
    for (var seed = 0; seed < 30; seed++) {
      final r = TreasureRound(bank, spots: 3, seed: seed);
      final answers = [for (final q in r.questions) q.options[q.answerIndex]];
      expect(answers.toSet().length, 3, reason: '$answers');
    }
    // 只有两种答案却要 3 格：用重复的题补满。
    final r = TreasureRound(bank.take(2).toList(), spots: 3, seed: 1);
    expect(r.questions.length, 2);
  });

  test('U1、U4 题库至少 14 题（9 格一局不会几乎每局同题）', () {
    for (final u in [1, 4]) {
      final d = jsonDecode(
        File('assets/data/pep/question_bank/unit${u}_listen_choose.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>;
      expect((d['questions'] as List).length, greaterThanOrEqualTo(14));
    }
  });

  testWidgets('挖到后亮出宝物，格子分片区显示', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TreasurePage(
          assetPath: 'assets/data/pep/unit1.json',
          bankSource: _bank([
            ('apple', '宝一', '错'),
            ('banana', '宝二', '错'),
            ('grape', '宝三', '错'),
          ]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('treasure-zone-0')), findsOneWidget);
    expect(find.textContaining('片区 1：已挖到 0/3'), findsOneWidget);
    await tester.tap(
      find
          .byWidgetPredicate(
            (w) => w is Text && RegExp(r'^宝[一二三]$').hasMatch(w.data ?? ''),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('treasure-found')), findsOneWidget);
    expect(find.textContaining('挖到了！宝物是「宝'), findsOneWidget);
    expect(find.textContaining('片区 1：已挖到 1/3'), findsOneWidget);
  });

  testWidgets('六个单元的真实题库都能挖完整局到结算', (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (var u = 1; u <= 6; u++) {
      final src = File(
        'assets/data/pep/question_bank/unit${u}_listen_choose.json',
      ).readAsStringSync();
      final order = TreasureRound(
        parseListenChooseBank(src),
        spots: 9,
        seed: 5,
      ).questions;
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(u),
          home: TreasurePage(
            assetPath: 'assets/data/pep/unit$u.json',
            bankSource: src,
            seed: 5,
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final q in order) {
        final f = find.byKey(Key('lc-option-${q.answerIndex}'));
        await tester.ensureVisible(f);
        await tester.tap(f);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'U$u');
      }
      expect(
        find.byKey(const Key('treasure-result')),
        findsOneWidget,
        reason: 'U$u 没有到结算',
      );
    }
  });
}
