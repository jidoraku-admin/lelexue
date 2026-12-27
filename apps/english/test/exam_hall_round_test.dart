import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/exam_hall_adapter.dart';
import 'package:lelexue_english/domain/exam_hall_round.dart';
import 'package:lelexue_english/domain/listen_place_round.dart';
import 'package:lelexue_english/domain/sentence_blocks_round.dart';
import 'package:lelexue_english/domain/unit_loader.dart';
import 'package:lelexue_english/domain/word_drag_round.dart';

const _slots = [
  ListenPlaceSlot(id: 'desk', label: 'desk'),
  ListenPlaceSlot(id: 'bag', label: 'bag'),
];

ExamHallRound _exam() => ExamHallRound(
  examiner: '考官',
  scrollTitle: '古籍',
  stages: [
    WordDragStage(
      WordDragRound(
        items: const [
          WordDragItem(id: 'cat', word: 'cat', parts: ['c', 'a', 't']),
        ],
      ),
    ),
    SentenceBlocksStage(
      SentenceBlocksRound(
        items: const [
          SentenceBlocksItem(
            id: 'hi',
            sentence: 'I am Tom',
            chunks: ['I', 'am', 'Tom'],
          ),
        ],
      ),
    ),
    ListenPlaceStage(
      ListenPlaceRound(
        items: const [
          ListenPlaceItem(
            item: 'cat',
            slot: 'desk',
            prompt: 'Put the cat.',
            options: ['cat', 'dog'],
            slots: _slots,
          ),
        ],
      ),
    ),
  ],
);

/// 答对当前题：拼词、拼句按下标 s<i>←p<i> 放；摆放把目标物品放进目标位置。
void _solve(ExamStage s) {
  if (s is WordDragStage) {
    for (var i = 0; i < s.round.current.parts.length; i++) {
      s.engine.place('s$i', 'p$i');
    }
  } else if (s is SentenceBlocksStage) {
    for (var i = 0; i < s.round.current.chunks.length; i++) {
      s.engine.place('s$i', 'p$i');
    }
  } else if (s is ListenPlaceStage) {
    s.engine.place(s.round.current.slot, s.round.current.item);
    final also = s.round.current.also;
    if (also != null) s.engine.place(also.slot, also.item);
  }
  expect(s.noteResult(s.engine.submit().completed), isTrue);
}

void _wrongOnce(ExamStage s) {
  s.engine.clear();
  expect(s.noteResult(s.engine.submit().completed), isFalse);
}

void main() {
  test('EN-T-556：听音摆放一式看过整句文字再摆对，这一式不算一次答对', () {
    final stage = ListenPlaceStage(
      ListenPlaceRound(
        items: const [
          ListenPlaceItem(
            item: 'cat',
            slot: 'desk',
            prompt: 'Put the cat.',
            options: ['cat', 'dog'],
            slots: _slots,
          ),
        ],
      ),
    );
    stage.engine.place('desk', 'cat');
    expect(
      stage.round.noteResult(stage.engine.submit().completed, usedText: true),
      isTrue,
    );
    expect(stage.totalWrong, 0);
    expect(stage.cleanFirstTry, isFalse);
  });

  test('依次过三式，全部做完得古籍页并带出已学内容', () {
    final r = _exam();
    expect(r.stageCount, 3);
    for (var i = 0; i < 3; i++) {
      expect(r.stageIndex, i);
      expect(r.stageDone, isFalse);
      _solve(r.stage);
      expect(r.stageDone, isTrue);
      r.nextStage();
    }
    expect(r.isFinished, isTrue);
    expect(r.passed, isTrue);
    expect(r.reviewMoves, isEmpty);
    expect(r.learned, ['cat', 'I am Tom']);
  });

  test('没做完当前式不能进下一式；最后一式后无变化', () {
    final r = _exam();
    r.nextStage();
    expect(r.stageIndex, 0);
    for (var i = 0; i < 3; i++) {
      _solve(r.stage);
      r.nextStage();
    }
    r.nextStage();
    expect(r.stageIndex, 2);
  });

  test('答错可重来、不扣分：错 1 至 2 次仍过式', () {
    final r = _exam();
    _wrongOnce(r.stage);
    _wrongOnce(r.stage);
    _solve(r.stage);
    expect(r.stage.totalWrong, 2);
    r.nextStage();
    _solve(r.stage);
    r.nextStage();
    _solve(r.stage);
    expect(r.passed, isTrue);
  });

  test('连续答错 2 次自动降档', () {
    final r = _exam();
    _wrongOnce(r.stage);
    expect(r.stage.justSimplified, isFalse);
    _wrongOnce(r.stage);
    expect(r.stage.justSimplified, isTrue);
  });

  test('某式错到 3 次：没过，列出回去温习哪一式，不得古籍', () {
    final r = _exam();
    _solve(r.stage);
    r.nextStage();
    for (var i = 0; i < ExamHallRound.weakAt; i++) {
      _wrongOnce(r.stage);
    }
    _solve(r.stage);
    r.nextStage();
    _solve(r.stage);
    expect(r.isFinished, isTrue);
    expect(r.passed, isFalse);
    expect(r.reviewMoves, ['句子积木']);
  });

  test('数据驱动：6 个单元数据各跑一遍，有考官和古籍页，可玩到通过', () {
    const base = 'assets/data/pep';
    final exam = jsonDecode(
      File('$base/exam_hall.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final place = jsonDecode(
      File('$base/listen_place.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    for (final key in ['unit1', 'unit2', 'unit3', 'unit4', 'unit5', 'unit6']) {
      final src = File('$base/$key.json').readAsStringSync();
      final r = examHallFromData(
        examJson: exam,
        unitKey: key,
        unit: const UnitLoader().parse(src),
        unitJson: jsonDecode(src) as Map<String, dynamic>,
        listenPlaceJson: place,
      );
      expect(r, isNotNull, reason: key);
      expect(r!.stageCount, greaterThanOrEqualTo(1), reason: key);
      expect(r.examiner, isNotEmpty, reason: key);
      expect(r.scrollTitle, isNotEmpty, reason: key);
      for (var si = 0; si < r.stageCount; si++) {
        while (!r.stageDone) {
          _solve(r.stage);
          if (!r.stageDone) r.stage.next();
        }
        r.nextStage();
      }
      expect(r.passed, isTrue, reason: key);
    }
  });

  test('适配层：缺单元或没有任何可用任务返回 null；未知类型与题数 0 跳过', () {
    final src = File('assets/data/pep/unit1.json').readAsStringSync();
    ExamHallRound? build(Map<String, dynamic> exam, String key) =>
        examHallFromData(
          examJson: exam,
          unitKey: key,
          unit: const UnitLoader().parse(src),
          unitJson: jsonDecode(src) as Map<String, dynamic>,
          listenPlaceJson: const {},
        );
    expect(build({'units': <String, dynamic>{}}, 'unit1'), isNull);
    expect(
      build({
        'units': {
          'unit1': {
            'tasks': [
              {'kind': 'unknown'},
              {'kind': 'word_drag', 'count': 0},
              {'kind': 'listen_place'},
            ],
          },
        },
      }, 'unit1'),
      isNull,
    );
    final ok = build({
      'units': {
        'unit1': {
          'tasks': [
            {'kind': 'word_drag', 'count': 1},
          ],
        },
      },
    }, 'unit1');
    expect(ok!.stageCount, 1);
    expect(ok.stage.total, 1);
  });
}
