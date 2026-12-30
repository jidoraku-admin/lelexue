// EN-T-760：英语单元测试适配器、开放条件与整场流程（入口→作答→交卷→结果→补学→换题重考）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/exam/english_exam_data.dart';
import 'package:lelexue_english/exam/english_exam_flow.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart';
import 'package:shared/progress/progress_store.dart';

Future<String> _read(String f) async => File(f).readAsStringSync();

Future<(ExamSpec, List<ExamQuestion>)> _load(int unit) async =>
    (await loadEnglishExamSpec(_read), await loadEnglishExamBank([unit], _read));

void main() {
  group('数据适配', () {
    test('单元代码与课编号换算', () {
      expect(englishExamUnitId('unit1'), 'u01');
      expect(englishExamUnitId('unit12'), 'u12');
      expect(englishExamUnitId('abc'), isNull);
      expect(englishExamLessonOf('u3-b'), (unit: 3, lesson: 2));
      expect(englishExamLessonOf('math.g3'), isNull);
    });

    test('坏题跳过、听音题保留录音标签，不抛异常', () {
      const json = '{"items":['
          '{"id":"a","unit":"u01","knowledgePoints":["k1","k2"],"stem":{"text":"x"},"options":[{"text":"1"},{"text":"2"}],"answer":{"kind":"choice","index":1}},'
          '{"id":"b","unit":"u01","knowledgePoints":["k1"],"stem":{"text":"x"},"options":[{"text":"1"},{"text":"2"}],"answer":{"kind":"choice","index":5}},'
          '{"id":"c","unit":"u01","itemType":"english.exam_listen_choice","knowledgePoints":["k1"],"stem":{"text":"x"},"options":[{"text":"1"},{"text":"2"}],"answer":{"kind":"choice","index":0},"params":{"audio":"audio/a.wav"}},'
          '{"id":"e","unit":"u01","itemType":"english.exam_listen_choice","knowledgePoints":["k1"],"stem":{"text":"x"},"options":[{"text":"1"},{"text":"2"}],"answer":{"kind":"choice","index":0},"params":{"audio":"audio/a.wav","audioLabel":"nice"}},'
          '{"id":"d","unit":"u01","knowledgePoints":["k1"],"stem":{"text":"x"},"answer":{"kind":"fill","values":["1"]}}]}';
      final qs = parseEnglishExamItems(json);
      expect(qs.map((q) => q.id), ['a', 'e']); // 听音题缺 audioLabel（c）跳过；有的（e）带 params 保留
      expect(qs.last.params['audioLabel'], 'nice');
      expect(qs.first.answers, ['2']);
      expect(qs.first.kpIds, ['k1', 'k2']);
      expect(parseEnglishExamItems('不是 JSON'), isEmpty);
    });

    test('六个单元：题全在 spec 内、答案在选项里、选项不重复、都有讲解', () async {
      for (var u = 1; u <= 6; u++) {
        final (spec, bank) = await _load(u);
        final id = 'u0$u';
        expect(bank, isNotEmpty, reason: id);
        expect(bank.every((q) => q.unitId == id), isTrue);
        final r = validateBank(spec, bank);
        final bad = r.errors.where((e) => e.contains('超纲') || e.contains('标注单元'));
        expect(bad, isEmpty, reason: bad.join('\n'));
        for (final q in bank) {
          expect(q.options, contains(q.answers.single), reason: q.id);
          expect(q.options.toSet().length, q.options.length, reason: '${q.id} 选项重复');
          expect(q.explanation, isNotEmpty, reason: q.id);
        }
      }
    });
  });

  group('组卷与评分', () {
    test('六个单元都能组卷：不超题量、不重复题、同种子复现、全对 100 分、全不答 0 分', () async {
      for (var u = 1; u <= 6; u++) {
        final (spec, bank) = await _load(u);
        final scope = ExamScope.unit('u0$u');
        final p = composeExam(spec: spec, scope: scope, bank: bank, seed: 7);
        expect(p.questions, isNotEmpty, reason: 'u0$u');
        expect(p.questions.length, lessThanOrEqualTo(spec.defaults.unitCount));
        expect(p.questions.map((q) => q.id).toSet().length, p.questions.length);
        expect(p.points.fold<int>(0, (a, b) => a + b), 100);
        expect(
          composeExam(spec: spec, scope: scope, bank: bank, seed: 7).questions.map((q) => q.id),
          p.questions.map((q) => q.id),
        );
        expect(scoreExam(p, {for (final q in p.questions) q.id: q.answers}, spec.defaults).score, 100);
        expect(scoreExam(p, {}, spec.defaults).score, 0);
      }
    });
  });

  group('开放条件', () {
    test('各课 2★ 才就绪；没到只提示不锁；全解锁开关恒开放', () async {
      final (spec, _) = await _load(1);
      final scope = ExamScope.unit('u01');
      final none = LessonStarsGate(spec: spec, starsOf: (_) => 0).readiness(scope);
      expect(none.ready, isFalse);
      expect(none.remainingLessons, 3);
      expect(none.canEnter, isTrue);
      expect(LessonStarsGate(spec: spec, starsOf: (_) => 2).readiness(scope).ready, isTrue);
      expect(LessonStarsGate(spec: spec, starsOf: (_) => 0, unlockAll: true).readiness(scope).ready, isTrue);
    });
  });

  group('整场流程', () {
    testWidgets('入口→作答→交卷→结果→补学→换题重考（360×640）', (t) async {
      await t.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final (spec, bank) = await t.runAsync(() => _load(1)) as (ExamSpec, List<ExamQuestion>);
      final scope = ExamScope.unit('u01');
      final storage = InMemoryProgressStorage();
      var seed = 10;
      String? studied;
      await t.pumpWidget(MaterialApp(
        home: EnglishExamFlow(
          scope: scope,
          title: '单元测试',
          spec: spec,
          bank: bank,
          userId: UserId('stu-1'),
          storage: storage,
          readiness: const ExamReadiness(ready: false, remainingLessons: 2),
          onStudyLesson: (l) => studied = l,
          onExit: () {},
          seedOf: () => seed++,
          nowIso: () => '2026-12-30T00:00:00Z',
        ),
      ));
      await t.pumpAndSettle();
      expect(find.textContaining('还有 2 课没学完'), findsOneWidget);
      await t.tap(find.byKey(const Key('exam-start')));
      await t.pumpAndSettle();

      final paper = composeExam(spec: spec, scope: scope, bank: bank, seed: 10, history: const ExamComposeHistory());
      final n = paper.questions.length;
      expect(find.text('第 1/$n 题'), findsOneWidget);
      // 前一半按标准答案作答，后一半故意答错；作答中不出现对错字样。
      String pick(int i) {
        final q = paper.questions[i];
        return i < n ~/ 2 ? q.answers.single : q.options.firstWhere((o) => o != q.answers.single);
      }

      for (var i = 0; i < n; i++) {
        await t.tap(find.text(pick(i)).first);
        await t.pump();
        expect(find.textContaining('答对'), findsNothing);
        expect(find.textContaining('答错'), findsNothing);
        if (i < n - 1) {
          await t.tap(find.byKey(const Key('exam-next')));
          await t.pumpAndSettle();
        }
      }
      await t.tap(find.byKey(const Key('exam-submit')).first);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('exam-confirm-submit')));
      await t.pumpAndSettle();

      final expected = scoreExam(paper, {for (var i = 0; i < n; i++) paper.questions[i].id: [pick(i)]}, spec.defaults);
      expect(find.text('${expected.score} 分'), findsOneWidget);
      final h = await ExamHistoryStore(storage: storage, subject: SubjectCode.english, userId: UserId('stu-1')).load(scope);
      expect(h.attempts.single.score, expected.score);

      final weak = expected.unmasteredKpIds;
      expect(weak, isNotEmpty);
      final kp = spec.unit('u01')!.points.firstWhere((p) => p.kpId == weak.first);
      await t.scrollUntilVisible(find.byKey(Key('exam-study-${weak.first}')), 200, scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(find.byKey(Key('exam-study-${weak.first}')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(Key('exam-study-${weak.first}')));
      expect(studied, kp.lessonId);

      // 重考按钮在结果页上半部，先滚回顶部。
      await t.drag(find.byType(Scrollable).first, const Offset(0, 5000));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.byKey(const Key('exam-retake')), 200, scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(find.byKey(const Key('exam-retake')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('exam-retake')));
      await t.pumpAndSettle();
      expect(find.textContaining('第 1/'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });
}
