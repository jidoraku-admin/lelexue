import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/lesson_catalog.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

Unit load(int n) => const UnitLoader().parse(
  File('assets/data/unit$n.json').readAsStringSync(),
);

void main() {
  test('PEP 数据：课按 lessons 挂接，认词题不跨课重复', () {
    for (var n = 1; n <= 6; n++) {
      final u = const UnitLoader().parse(
        File('assets/data/pep/unit$n.json').readAsStringSync(),
      );
      expect(u.lessonDefs, isNotEmpty, reason: u.code);
      final ls = lessonsOf(u);
      expect(ls.length, u.lessonDefs.length, reason: u.code);
      expect(ls.any((l) => l.steps.isNotEmpty), isTrue, reason: u.code);
      final ids = [
        for (final l in ls)
          for (final s in l.steps)
            if (s.kind == LessonStepKind.word)
              for (final q in s.level.questions) q.id,
      ];
      expect(ids.length, ids.toSet().length, reason: u.code);
    }
  });

  test('六个单元都按三课挂接，且至少两课有步骤', () {
    for (var n = 1; n <= 6; n++) {
      final u = load(n);
      final lessons = lessonsOf(u);
      expect(lessons.length, 3, reason: u.code);
      expect(
        lessons.where((l) => l.steps.isNotEmpty).length,
        greaterThanOrEqualTo(2),
      );
    }
  });

  test('认词题按页码归课，题目不跨课重复', () {
    final u = load(1);
    final ls = lessonsOf(u);
    final w1 = ls[0].steps.first.level.questions.map((q) => q.id).toSet();
    expect(w1.contains('w-hello') || w1.contains('wz-hello'), isTrue);
    final ids = [
      for (final l in ls)
        for (final q in l.questions) q.id,
    ];
    expect(ids.length, ids.toSet().length);
  });

  test('解锁：课内按步骤、跨课按上一课最后一步；解锁全开不受限', () {
    final u = load(1);
    final ls = lessonsOf(u);
    final p = Progress();
    bool open(int l, int s, {bool all = false}) =>
        lessonStepUnlocked(p, ls, l, s, unit: u, unlockAll: all);
    expect(open(0, 0), isTrue);
    expect(open(0, 1), isFalse);
    expect(open(1, 0), isFalse);
    expect(open(2, 0, all: true), isTrue);
    for (final s in ls[0].steps) {
      p.record(s.level.id, 1);
    }
    expect(open(0, 1), isTrue);
    expect(open(1, 0), isTrue);
    expect(lessonStars(p, ls[0]), 1);
    expect(lessonProgress(p, ls[0]), 1.0);
  });

  test('首关锁定时第一课不可进', () {
    final u = load(2);
    final ls = lessonsOf(u);
    expect(
      lessonStepUnlocked(
        Progress(),
        ls,
        0,
        0,
        unit: u,
        firstLessonLocked: true,
        unlockAll: false,
      ),
      isFalse,
    );
  });

  test('兼容已有进度：旧关星级计入对应课，不降星', () {
    final u = load(1);
    final ls = lessonsOf(u);
    final p = Progress()
      ..record('word-1', 2)
      ..record('sentence-1', 3);
    final wordStep = ls[0].steps.firstWhere(
      (s) => s.kind == LessonStepKind.word,
    );
    expect(lessonStepStars(p, wordStep, u), 2);
    p.record(wordStep.level.id, 1);
    expect(lessonStepStars(p, wordStep, u), 2);
    final sent = ls[1].steps.firstWhere(
      (s) => s.kind == LessonStepKind.sentence,
    );
    expect(lessonStepStars(p, sent, u), 3);
  });

  test('听选、补全对话步骤按课筛题，并按顺序排在句型前后', () {
    final u = load(2);
    final banks = {
      'listen_choose': File(
        'assets/data/question_bank/unit2_listen_choose.json',
      ).readAsStringSync(),
      'complete_dialogue': File(
        'assets/data/question_bank/unit2_complete_dialogue.json',
      ).readAsStringSync(),
    };
    final ls = lessonsOf(u, banks: banks);
    for (final l in ls) {
      final kinds = l.steps.map((s) => s.kind).toList();
      expect(kinds, contains(LessonStepKind.listen), reason: l.title);
      expect(kinds, contains(LessonStepKind.dialogue), reason: l.title);
      for (final s in l.steps.where((s) => s.isBank)) {
        expect(s.bankCount, greaterThan(0));
        final (_, again) = filterBankByLesson(s.bankSource!, l.number);
        expect(again, s.bankCount);
        expect(filterBankByLesson(s.bankSource!, l.number == 1 ? 2 : 1).$2, 0);
      }
    }
    // 不传题库时与之前一致，不出现这两步。
    expect(lessonsOf(u).expand((l) => l.steps).any((s) => s.isBank), isFalse);
  });

  test('题型作答结果换星级', () {
    expect(bankStepStars(6, 6), 3);
    expect(bankStepStars(5, 6), 2);
    expect(bankStepStars(4, 6), 1);
    expect(bankStepStars(3, 6), 0);
    expect(bankStepStars(0, 0), 0);
  });
}
