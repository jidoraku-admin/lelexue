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
}
