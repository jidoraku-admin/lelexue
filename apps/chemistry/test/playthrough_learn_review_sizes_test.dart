// 「学」页与「复查」页在两种屏幕（宽屏 1905×840、手机 360×640）下的版面走查：
// 学页：七个单元每一课从第一屏点到「收入知识卡册」，检查屏先故意答错一次再答对；
// 复查页：题库每一道题单独放进页面，答错出正确答案与讲解，再进结算。溢出会让测试报错。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/lesson_question_loader.dart';
import 'package:lelexue_chemistry/content/question.dart';
import 'package:lelexue_chemistry/content/unit1_question_loader.dart';
import 'package:lelexue_chemistry/learn/learn_data.dart';
import 'package:lelexue_chemistry/learn/learn_progress.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/learn/learn_page.dart';
import 'package:lelexue_chemistry/slices/review/review_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

const _sizes = <String, Size>{
  '宽屏 1905×840': Size(1905, 840),
  '手机 360×640': Size(360, 640),
};

Map<String, LearnLesson> _lessons() {
  final out = <String, LearnLesson>{};
  for (var u = 1; u <= 7; u++) {
    final n = u.toString().padLeft(2, '0');
    final f = File('assets/rj/g9a/learn/unit$n.json');
    if (f.existsSync()) out.addAll(parseLearnUnit(f.readAsStringSync()));
  }
  return out;
}

List<Question> _questions() {
  final out = <Question>[
    for (final l in parseLessonQuestions(
      File('assets/rj/g9a/data/chemistry_lesson_questions.json')
          .readAsStringSync(),
    ).values)
      ...l,
  ];
  for (var u = 1; u <= 7; u++) {
    final f = File('assets/rj/g9a/data/chemistry_unit${u}_questions.json');
    if (!f.existsSync()) continue;
    for (final l in parseUnitQuestions(f.readAsStringSync()).sets.values) {
      out.addAll(l);
    }
  }
  return out;
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f, warnIfMissed: false);
  await t.pump(const Duration(milliseconds: 50));
}

void main() {
  final lessons = _lessons();
  final questions = _questions();

  for (final e in _sizes.entries) {
    testWidgets('${e.key}：${lessons.length} 课「学」页逐屏走到收入知识卡册', (t) async {
      t.view.physicalSize = e.value;
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      final bad = <String>[];
      for (final entry in lessons.entries) {
        final lesson = entry.value;
        await t.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: LearnPage(
              lesson: lesson,
              title: entry.key,
              progress: LearnProgress(
                storage: InMemoryProgressStorage(),
                userId: UserId('u-${entry.key}'),
              ),
            ),
          ),
        );
        await t.pump(const Duration(milliseconds: 100));
        var guard = 0;
        void note(Object? ex, int idx) {
          if (ex == null) return;
          final scr = idx < lesson.screens.length ? lesson.screens[idx] : null;
          final first = (ex is FlutterError ? ex.toStringDeep() : ex.toString())
              .split('\n')
              .firstWhere((l) => l.contains('overflowed'), orElse: () => '$ex');
          bad.add(
            '${e.key} ${entry.key} 屏${idx + 1}（${scr?.type.name} ${scr?.animKey ?? ''}）：$first',
          );
        }

        note(t.takeException(), 0);
        while (find.byKey(const Key('learn-finish')).evaluate().isEmpty &&
            guard < 60) {
          if (find.byKey(const Key('learn-option-0')).evaluate().isNotEmpty) {
            for (var i = 0; i < 6; i++) {
              final o = find.byKey(Key('learn-option-$i'));
              if (o.evaluate().isEmpty) break;
              await _tap(t, o);
              note(t.takeException(), guard);
              if (find
                  .byKey(const Key('learn-check-right'))
                  .evaluate()
                  .isNotEmpty) {
                break;
              }
            }
          }
          final next = find.byKey(const Key('learn-next'));
          if (next.evaluate().isEmpty) break;
          await _tap(t, next);
          guard++;
          note(t.takeException(), guard);
        }
        if (find.byKey(const Key('learn-finish')).evaluate().isEmpty) {
          bad.add('${entry.key} 没走到最后一屏');
        }
      }
      expect(bad, isEmpty, reason: bad.take(20).join('\n'));
    });

    testWidgets('${e.key}：${questions.length} 道题逐题放进复查页，答错出讲解', (t) async {
      t.view.physicalSize = e.value;
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      final bad = <String>[];
      for (final q in questions) {
        await t.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: ReviewPage(
              question: q,
              scoring: ChemistryScoring(userId: UserId('u')),
            ),
          ),
        );
        final wrong = (q.answerIndex + 1) % q.options.length;
        final f = find.text(q.options[wrong]);
        if (f.evaluate().isEmpty) {
          bad.add('${q.id} 找不到选项');
          continue;
        }
        await _tap(t, f.first);
        if (find.byKey(const Key('review-guide-wrong')).evaluate().isEmpty) {
          bad.add('${q.id} 没出答错提示');
        }
        if (find.textContaining(q.explanation).evaluate().isEmpty) {
          bad.add('${q.id} 没出讲解');
        }
        await _tap(t, find.byKey(const Key('review-to-settlement')));
        if (find.byKey(const Key('chem-settlement')).evaluate().isEmpty) {
          bad.add('${q.id} 没进结算');
        }
      }
      expect(bad, isEmpty, reason: bad.take(20).join('\n'));
    });
  }
}
