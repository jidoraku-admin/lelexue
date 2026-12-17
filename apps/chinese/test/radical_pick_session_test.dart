import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/radical_pick_adapter.dart';
import 'package:lelexue_chinese/domain/radical_pick_session.dart';
import 'package:shared/game_kit/game_kit.dart';

ChineseUnitData loadData() => ChineseUnitData.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  group('适配层 buildRadicalPickQuestions', () {
    test('每题的答案都在候选字中，且候选不少于 2 个', () {
      final qs = buildRadicalPickQuestions(loadData(), random: Random(1));
      expect(qs, isNotEmpty);
      for (final q in qs) {
        expect(q.options.any((o) => o.id == q.answer.id), isTrue);
        expect(q.options.length, greaterThanOrEqualTo(2));
      }
    });

    test('题干偏旁只与答案一致，干扰项偏旁都不同', () {
      final qs = buildRadicalPickQuestions(loadData(), random: Random(1));
      for (final q in qs) {
        expect(q.answer.hint, q.radical);
        for (final o in q.options) {
          if (o.id == q.answer.id) continue;
          expect(o.hint, isNot(q.radical));
        }
      }
    });

    test('同一个字只出一题（去重）', () {
      final data = loadData();
      final qs = buildRadicalPickQuestions(data, random: Random(1));
      final ids = qs.map((q) => q.answer.id).toList();
      expect(ids.toSet().length, ids.length);
    });
  });

  group('RadicalPickSession', () {
    late List<GameAnswer> answers;
    late DateTime now;
    late RadicalPickSession session;

    RadicalPickSession build() {
      final config = buildRadicalPickConfig(
        loadData(),
        answers.add,
        random: Random(7),
      );
      return RadicalPickSession(config, clock: () => now);
    }

    setUp(() {
      answers = [];
      now = DateTime(2026, 11, 29, 9);
      session = build();
    });

    int indexOfAnswer() {
      final q = session.current!;
      return q.options.indexWhere((o) => o.id == q.answer.id);
    }

    int indexOfWrong() {
      final q = session.current!;
      return q.options.indexWhere((o) => o.id != q.answer.id);
    }

    test('选错不前进，报告 correct:false，且允许立即重选', () {
      final before = session.current!.answer.id;
      expect(session.pick(indexOfWrong()), RadicalOutcome.wrong);
      expect(session.current!.answer.id, before);
      expect(session.solvedCount, 0);
      expect(answers.single.correct, isFalse);
      expect(answers.single.itemId, before);

      expect(session.pick(indexOfAnswer()), RadicalOutcome.correct);
      expect(session.solvedCount, 1);
      expect(answers.last.correct, isTrue);
    });

    test('A2：答错点继续后该题移到队尾，答对才算过', () {
      final q = session.current!;
      session.pick(indexOfWrong());
      expect(session.wrongPending, isTrue);
      session.continueAfterWrong();
      expect(session.wrongPending, isFalse);
      expect(session.current, isNot(same(q)));
      var guard = 0;
      while (!session.isComplete && guard++ < 500) {
        session.pick(indexOfAnswer());
      }
      expect(session.isComplete, isTrue);
      expect(session.solvedCount, session.total);
    });

    test('答完全部题后 isComplete 为真，再答抛出 StateError', () {
      while (!session.isComplete) {
        session.pick(indexOfAnswer());
      }
      expect(session.current, isNull);
      expect(session.solvedCount, session.total);
      expect(() => session.pick(0), throwsStateError);
    });

    test('越界的候选序号抛出 RangeError', () {
      expect(() => session.pick(-1), throwsRangeError);
      expect(() => session.pick(99), throwsRangeError);
    });

    test('配置校验：题目为空或答案不在候选中时拒绝', () {
      expect(
        () => RadicalPickConfig(questions: const [], onAnswer: (_) {}),
        throwsArgumentError,
      );
      const a = GameItem(id: 'a', prompt: '招');
      const b = GameItem(id: 'b', prompt: '读');
      const c = GameItem(id: 'c', prompt: '球');
      expect(
        () => RadicalPickConfig(
          questions: const [
            RadicalQuestion(radical: '扌', options: [b, c], answer: a),
          ],
          onAnswer: (_) {},
        ),
        throwsArgumentError,
      );
    });
  });
}
