// 课内选择题页（QuizPage）在两种屏幕下的版面与答错讲解：题库里每一道题单独放进页面，
// 点错一个选项，确认出现正确答案与讲解，且没有版面溢出（溢出会让测试报错）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/lesson_question_loader.dart';
import 'package:lelexue_chemistry/content/question.dart';
import 'package:lelexue_chemistry/content/unit1_question_loader.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/quiz_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

const _sizes = <String, Size>{
  '宽屏 1905×840': Size(1905, 840),
  '手机 360×640': Size(360, 640),
};

List<Question> _all() {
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
    final sets = parseUnitQuestions(f.readAsStringSync()).sets;
    for (final l in sets.values) {
      out.addAll(l);
    }
  }
  return out;
}

void main() {
  final all = _all();
  for (final e in _sizes.entries) {
    testWidgets('${e.key}：${all.length} 道题逐题放进页面，答错出讲解', (t) async {
      t.view.physicalSize = e.value;
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      final bad = <String>[];
      for (final q in all) {
        await t.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: QuizPage(
              title: '练一练',
              questions: [q],
              scoring: ChemistryScoring(userId: UserId('u')),
            ),
          ),
        );
        final wrong = (q.answerIndex + 1) % q.options.length;
        Future<void> tapK(Finder f) async {
          await t.ensureVisible(f);
          await t.pump();
          await t.tap(f, warnIfMissed: false);
          await t.pump();
        }

        if (q.level == 2 && q.options.length >= 2) {
          await tapK(find.byKey(Key('classify-yes-$wrong')));
        } else if (q.level == 3 && q.options.length >= 3) {
          for (var i = 0; i < q.options.length; i++) {
            if (i != wrong) await tapK(find.byKey(Key('eliminate-card-$i')));
          }
          await tapK(find.byKey(const Key('eliminate-submit')));
        } else {
          final f = find.text(q.options[wrong]);
          if (f.evaluate().isEmpty) {
            bad.add('${q.id} 找不到选项');
            continue;
          }
          await tapK(f.first);
        }
        if (find.textContaining(q.explanation).evaluate().isEmpty) {
          bad.add('${q.id} 没出讲解');
        }
      }
      expect(bad, isEmpty, reason: bad.take(20).join('\n'));
    });
  }
}
