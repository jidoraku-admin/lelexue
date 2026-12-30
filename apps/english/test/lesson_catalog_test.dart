import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/question_type_bank.dart';
import 'package:lelexue_english/domain/lesson_catalog.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

Unit load(int n) => const UnitLoader().parse(
  File('assets/data/pep/unit$n.json').readAsStringSync(),
);

void main() {
  test('PEP 单元按数据里的 lessons 挂接成三课', () {
    for (var n = 1; n <= 6; n++) {
      final u = const UnitLoader().parse(
        File('assets/data/pep/unit$n.json').readAsStringSync(),
      );
      expect(u.lessons.length, 3, reason: u.code);
      final ls = lessonsOf(u);
      expect(ls.length, 3, reason: u.code);
      expect(ls.any((l) => l.steps.isNotEmpty), isTrue, reason: u.code);
      // 同一课内认词题不重复；后面课认读不足一组时可复习本课自己列的词（EN-T-490④），所以不查跨课。
      for (final l in ls) {
        final ids = [
          for (final s in l.steps)
            if (s.kind == LessonStepKind.word)
              for (final q in s.level.questions) q.id,
        ];
        expect(ids.length, ids.toSet().length, reason: u.code);
        expect(
          ids.length,
          greaterThanOrEqualTo(3),
          reason: '${u.code} ${l.title} 认读不足一组',
        );
      }
    }
  });

  test('EN-T-384：六个单元每一课都有步骤，不再出现「本课题目待补充」', () {
    for (var n = 1; n <= 6; n++) {
      final path = 'assets/data/pep/unit$n.json';
      final u = load(n);
      final banks = <String, String>{};
      for (final e in questionTypeEntries) {
        final f = File(
          QuestionTypeBankRepository.bankPathFor(path, e.itemType),
        );
        if (f.existsSync()) banks[e.itemType] = f.readAsStringSync();
      }
      final lessons = lessonsOf(u, banks: banks);
      expect(lessons.length, 3, reason: u.code);
      for (final l in lessons) {
        expect(l.steps, isNotEmpty, reason: '${u.code} ${l.title}');
      }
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

  test('认词题按数据挂接归课，题目不跨课重复', () {
    final u = load(1);
    final ls = lessonsOf(u);
    final w1 = ls[0].steps.first.level.questions.map((q) => q.id).toSet();
    expect(w1.contains('w-name') || w1.contains('wz-name'), isTrue);
    // 同一课内不重复；第 3 课（Project）复习前课已学的词，所以不查跨课（EN-T-490⑤）。
    for (final l in ls) {
      final ids = [for (final q in l.questions) q.id];
      expect(ids.length, ids.toSet().length, reason: 'L${l.number}');
    }
  });

  test('EN-T-490⑤：U1 第 2 课认读含教材 B 部分动作词 smile/listen/help/share', () {
    final ls = lessonsOf(load(1));
    final w2 = [for (final q in ls[1].steps.first.level.questions) q.id]
        .join(' ');
    for (final w in ['smile', 'listen', 'help', 'share']) {
      expect(w2.contains('-$w'), isTrue, reason: w);
    }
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
    final p = Progress()..record('word-1', 2);
    final wordStep = ls[0].steps.firstWhere(
      (s) => s.kind == LessonStepKind.word,
    );
    expect(lessonStepStars(p, wordStep, u), 2);
    p.record(wordStep.level.id, 1);
    expect(lessonStepStars(p, wordStep, u), 2);
  });

  test('听选、补全对话步骤按课筛题，并按顺序排在句型前后', () {
    final u = load(2);
    final banks = {
      'listen_choose': File(
        'assets/data/pep/question_bank/unit2_listen_choose.json',
      ).readAsStringSync(),
      'complete_dialogue': File(
        'assets/data/pep/question_bank/unit2_complete_dialogue.json',
      ).readAsStringSync(),
    };
    final ls = lessonsOf(u, banks: banks);
    for (final l in ls) {
      for (final s in l.steps.where((s) => s.isBank)) {
        expect(s.bankCount, greaterThan(0));
        // 本课不足一组时由前面课补齐（EN-T-490④），所以步骤里的题数至少一组或等于全部可用题。
        final (_, again) = filterBankByLesson(
          s.bankSource!,
          l.number,
          minCount: lessonBankMin,
        );
        expect(again, s.bankCount);
        if (l.number > 1) {
          expect(s.bankCount, greaterThanOrEqualTo(lessonBankMin));
        }
      }
    }
    final kinds = {
      for (final l in ls)
        for (final s in l.steps) s.kind,
    };
    expect(kinds, contains(LessonStepKind.listen));
    expect(kinds, contains(LessonStepKind.dialogue));
    // 不传题库时与之前一致，不出现这两步。
    expect(lessonsOf(u).expand((l) => l.steps).any((s) => s.isBank), isFalse);
  });

  test('题型作答结果换星级', () {
    expect(bankStepStars(6, 6), 3);
    expect(bankStepStars(5, 6), 1); // 83%
    expect(bankStepStars(4, 6), 0); // 67%，不再给 1★（EN-T-804）
    expect(bankStepStars(3, 6), 0);
    expect(bankStepStars(0, 0), 0);
    // EN-T-804 边界：79% 不给星、80% 1★、89% 1★、90% 2★、100% 3★。
    expect(bankStepStars(79, 100), 0);
    expect(bankStepStars(80, 100), 1);
    expect(bankStepStars(89, 100), 1);
    expect(bankStepStars(90, 100), 2);
    expect(bankStepStars(100, 100), 3);
    expect(bankStepStars(0, 100), 0);
  });
}
