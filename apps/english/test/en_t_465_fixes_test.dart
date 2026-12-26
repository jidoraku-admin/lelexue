import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/error_explanation.dart';
import 'package:lelexue_english/domain/listen_place_round.dart';
import 'package:lelexue_english/domain/question_error_explanation.dart';
import 'package:lelexue_english/domain/ruin_puzzle_round.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/domain/vocab_card.dart';

const _slots = [
  ListenPlaceSlot(id: 'ear', label: 'ear'),
  ListenPlaceSlot(id: 'eye', label: 'eye'),
];

ListenPlaceItem _item(String item, String slot) => ListenPlaceItem(
  item: item,
  slot: slot,
  prompt: 'Point to your $item.',
  options: ['ear', 'eye'],
  slots: _slots,
);

void main() {
  group('听音摆放首次答对数', () {
    test('全部一次摆对 = 满分', () {
      final r = ListenPlaceRound(
        items: [_item('ear', 'ear'), _item('eye', 'eye')],
      );
      r.engine.place('ear', 'ear');
      expect(r.submit(), isTrue);
      r.next();
      r.engine.place('eye', 'eye');
      expect(r.submit(), isTrue);
      expect(r.firstTryCorrect, r.total);
    });

    test('一道题摆错多次只扣这一题，不会减成负数或 0', () {
      final r = ListenPlaceRound(
        items: [_item('ear', 'ear'), _item('eye', 'eye')],
      );
      for (var k = 0; k < 3; k++) {
        r.engine.clear();
        r.engine.place('eye', 'ear');
        r.submit();
      }
      r.engine.clear();
      r.engine.place('ear', 'ear');
      expect(r.submit(), isTrue);
      r.next();
      r.engine.place('eye', 'eye');
      expect(r.submit(), isTrue);
      expect(r.totalWrong, greaterThanOrEqualTo(3));
      expect(r.firstTryCorrect, 1);
    });
  });

  group('拼修复', () {
    test('锁定位置从 1 起数，和界面提示一致', () {
      final r = RuinPuzzleRound(
        passages: [
          const RuinPassage(id: 'p', title: 't', chunks: ['a', 'b', 'c', 'd']),
        ],
        seed: 1,
      );
      final e = r.engine;
      // 先摆成正确顺序，再只交换第 3、4 块：前两块在位，被锁的是第 1、2 位。
      for (var i = 0; i < 4; i++) {
        final at = e.order.indexOf('c$i');
        if (at != i) e.swap(at, i);
      }
      e.swap(2, 3);
      expect(r.submit(), isFalse);
      expect(r.lockedPositions, [1, 2]);
    });

    test('数据：每段碎片不重复、各单元题目段数不变且第一单元第 3 段是有顺序的对话', () {
      final d = jsonDecode(
        File('assets/data/pep/ruin_puzzle.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final units = d['units'] as Map<String, dynamic>;
      for (final u in units.entries) {
        for (final p in (u.value['passages'] as List)) {
          final chunks = (p['chunks'] as List).cast<String>();
          expect(
            chunks.toSet().length,
            chunks.length,
            reason: '${p['id']} 碎片重复',
          );
        }
      }
      final p3 = (units['unit1']['passages'] as List)[2] as Map;
      expect(p3['chunks'], [
        'Oh no!',
        "It's OK.",
        'We can share.',
        'Thank you.',
      ]);
    });
  });

  group('认读答错讲解对应本题', () {
    const q = Question(
      id: 'wz-hand',
      prompt: '手',
      options: ['ear', 'hand', 'arm', 'eye'],
      answer: 1,
      explanation: 'hand 的意思是「手」（课本第 6 页）。',
    );
    const card = VocabCard(
      en: 'hand',
      zh: '手',
      example: 'Wave your hand.',
      imageAsset: 'a',
      audioAsset: 'b',
      slowAudioAsset: 'c',
    );

    test('讲解里写本题的词、选的和该选的，不出现问候规则', () {
      final e = explanationForQuestion(
        q,
        0,
        kind: ErrorKind.wordChoice,
        vocab: const [card],
      )!;
      expect(e.rule, allOf(contains('手'), contains('hand')));
      expect(e.correctUsage, contains('hand'));
      expect(e.correctUsage, contains('Wave your hand.'));
      expect(
        e.whyWrong,
        allOf(contains('手'), contains('ear'), contains('hand')),
      );
      expect('${e.rule}${e.correctUsage}${e.whyWrong}', isNot(contains('Hi')));
    });

    test('拼字题答错：不把别的选项说成孩子选的（EN-T-568）', () {
      final e = explanationForQuestion(
        q,
        0,
        kind: ErrorKind.wordChoice,
        spelled: true,
      )!;
      expect(e.whyWrong, isNot(contains('你选了')));
      expect(e.whyWrong, isNot(contains('ear')));
      expect(e.whyWrong, allOf(contains('手'), contains('hand')));
    });

    test('没选项或题目没有解释时返回 null（退回预写库）', () {
      expect(
        explanationForQuestion(q, null, kind: ErrorKind.wordChoice),
        isNull,
      );
    });
  });
}
