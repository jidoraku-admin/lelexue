// MA-201：数学第 3 单元单元测试样板——数据、组卷、评分、开放条件、整场流程、单元页入口。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/exam/math_exam_data.dart';
import 'package:lelexue_math/exam/math_exam_flow.dart';
import 'package:lelexue_math/exam/math_exam_gate.dart';
import 'package:lelexue_math/exam/math_exam_launch.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_pages.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/widgets/ui_kit.dart';

Future<String> _read(String f) async => File(f).readAsStringSync();

Future<(ExamSpec, List<ExamQuestion>)> _load() async {
  final spec = await loadMathExamSpec(_read);
  final bank = await loadMathExamBank([3], _read, (n) => unitSpecFor(n)?.dataFile);
  return (spec, bank);
}

void main() {
  group('数据', () {
    test('第 1–7 单元题库校验：每个知识点有题、无超纲、单元对得上（MA-202）', () async {
      final spec = await loadMathExamSpec(_read);
      final bank = await loadMathExamBank([1, 2, 3, 4, 5, 6, 7], _read, (n) => unitSpecFor(n)?.dataFile);
      final r = validateBank(spec, bank);
      expect(r.errors, isEmpty, reason: r.errors.join('\n'));
    });

    test('规则文件解析成功：七个单元、分界在上半册、第 3 单元 13 个知识点', () async {
      final (spec, _) = await _load();
      expect(spec.units.length, 7);
      expect(spec.midtermUnitIds, ['u01', 'u02', 'u03', 'u04']);
      expect(spec.unit('u03')!.points.length, 13);
      expect(spec.unit('u03')!.points.first.lessonId, 'math.g3.v1.u03.l01');
    });

    test('题库校验：第 3 单元每个知识点都有题，没有超纲、单元对得上', () async {
      final (spec, bank) = await _load();
      final r = validateBank(spec, bank);
      final u3 = r.errors.where((e) => e.contains('u03') || e.contains('超纲') || e.contains('标注单元'));
      expect(u3, isEmpty, reason: u3.join('\n'));
      expect(bank.every((q) => q.unitId == 'u03'), isTrue);
    });

    test('考试专用题：每个知识点 3 道，答案与选项对得上，题干不重复平时练习', () async {
      final (spec, bank) = await _load();
      final only = bank.where((q) => q.examPool == true).toList();
      for (final p in spec.unit('u03')!.points) {
        expect(only.where((q) => q.kpId == p.kpId).length, 3, reason: p.kpId);
      }
      final practicePrompts = bank.where((q) => q.examPool != true).map((q) => q.prompt).toSet();
      expect(only.every((q) => !practicePrompts.contains(q.prompt)), isTrue);
      for (final q in bank) {
        expect(q.options, contains(q.answers.single), reason: q.id);
        expect(q.options.toSet().length, q.options.length, reason: '${q.id} 选项重复');
        expect(q.explanation, isNotEmpty, reason: q.id);
      }
      // 正确答案位置不能总在同一格。
      final pos = {for (final q in only) q.options.indexOf(q.answers.single)};
      expect(pos.length, 3);
    });

    test('适配：非选择题、坏题跳过，不抛异常', () {
      const good = '{"items":[{"id":"a","unit":"u03","knowledgePoints":["k"],"stem":{"text":"x"},'
          '"options":[{"text":"1"},{"text":"2"}],"answer":{"kind":"choice","index":1}},'
          '{"id":"b","unit":"u03","knowledgePoints":["k"],"stem":{"text":"x"},"options":[{"text":"1"},{"text":"2"}],"answer":{"kind":"choice","index":5}},'
          '{"id":"c","unit":"u03","knowledgePoints":["k"],"stem":{"text":"x"},"answer":{"kind":"fill","values":["1"]}}]}';
      final qs = parseMathExamItems(good);
      expect(qs.map((q) => q.id), ['a']);
      expect(qs.single.answers, ['2']);
      expect(parseMathExamItems('不是 JSON'), isEmpty);
    });
  });

  group('组卷与评分（第 3 单元）', () {
    test('20 题、13 个知识点全覆盖、不超纲、同种子复现、换种子换题', () async {
      final (spec, bank) = await _load();
      final scope = ExamScope.unit('u03');
      for (var s = 0; s < 30; s++) {
        final p = composeExam(spec: spec, scope: scope, bank: bank, seed: s);
        expect(p.questions.length, 20);
        expect({for (final q in p.questions) q.kpId}.length, 13, reason: 'seed $s');
        expect(p.shortfalls, isEmpty);
        expect(p.points.fold<int>(0, (a, b) => a + b), 100);
        expect(p.questions.map((q) => q.id).toSet().length, 20);
      }
      List<String> ids(int s) => composeExam(spec: spec, scope: scope, bank: bank, seed: s).questions.map((q) => q.id).toList();
      expect(ids(5), ids(5));
      expect(ids(5), isNot(ids(6)));
    });

    test('第 1–7 单元各自组卷：覆盖本单元全部知识点、无缺题、不重复（MA-202）', () async {
      final spec = await loadMathExamSpec(_read);
      final bank = await loadMathExamBank([1, 2, 3, 4, 5, 6, 7], _read, (n) => unitSpecFor(n)?.dataFile);
      for (final u in spec.units) {
        final want = u.points.map((e) => e.kpId).toSet();
        for (var s = 0; s < 10; s++) {
          final p = composeExam(spec: spec, scope: ExamScope.unit(u.unitId), bank: bank, seed: s);
          expect({for (final q in p.questions) q.kpId}, want, reason: '${u.unitId} seed $s');
          expect(p.shortfalls, isEmpty, reason: u.unitId);
          expect(p.points.fold<int>(0, (a, b) => a + b), 100, reason: u.unitId);
          expect(p.questions.map((q) => q.id).toSet().length, p.questions.length, reason: u.unitId);
        }
      }
    });

    test('至少一半来自考试专用池（和平时练习不全一样）', () async {
      final (spec, bank) = await _load();
      for (var s = 0; s < 30; s++) {
        final p = composeExam(spec: spec, scope: ExamScope.unit('u03'), bank: bank, seed: s);
        final only = p.questions.where((q) => q.examPool == true).length;
        expect(only / p.questions.length, greaterThanOrEqualTo(0.5), reason: 'seed $s');
      }
    });

    test('答案核对：全按标准答案作答得 100 分；全不答 0 分；每个知识点算对', () async {
      final (spec, bank) = await _load();
      final p = composeExam(spec: spec, scope: ExamScope.unit('u03'), bank: bank, seed: 3);
      final all = scoreExam(p, {for (final q in p.questions) q.id: q.answers}, spec.defaults);
      expect(all.score, 100);
      expect(all.level, ExamLevel.mastered);
      expect(all.unmasteredKpIds, isEmpty);
      expect(scoreExam(p, {}, spec.defaults).score, 0);
      // 逐题换成一个错选项：恰好得 0，每个知识点没掌握。
      final wrong = {
        for (final q in p.questions) q.id: [q.options.firstWhere((o) => o != q.answers.single)],
      };
      final w = scoreExam(p, wrong, spec.defaults);
      expect(w.score, 0);
      expect(w.unmasteredKpIds.length, 13);
    });

    test('「只考没掌握的」重考：只出指定知识点的题', () async {
      final (spec, bank) = await _load();
      final kp = spec.unit('u03')!.points[4].kpId;
      final p = composeExam(spec: spec, scope: ExamScope.unit('u03'), bank: bank, seed: 1, onlyKpIds: {kp});
      expect(p.questions.every((q) => q.kpId == kp), isTrue);
      expect(p.questions, isNotEmpty);
    });

    test('连考 3 次：后一次避开前两次出过的题', () async {
      final (spec, bank) = await _load();
      final scope = ExamScope.unit('u03');
      final seen = <String>{};
      var firstOverlap = -1;
      for (var round = 0; round < 3; round++) {
        final p = composeExam(
          spec: spec, scope: scope, bank: bank, seed: 100 + round,
          history: ExamComposeHistory(recentQuestionIds: {...seen}),
        );
        final ids = p.questions.map((q) => q.id).toSet();
        if (round == 1) firstOverlap = ids.intersection(seen).length;
        seen.addAll(ids);
      }
      // 第二次时第一次的 20 题要尽量避开：题库 118 题，足够不重复。
      expect(firstOverlap, 0);
    });
  });

  group('开放条件', () {
    int none(LessonSpec _) => 0;
    int two(LessonSpec _) => 2;

    test('各课 2★ 才就绪；没到只提示，不锁；全解锁开关恒开放', () {
      final r = mathUnitExamReadiness(3, none);
      expect(r.ready, isFalse);
      expect(r.remainingLessons, greaterThan(0));
      expect(r.canEnter, isTrue);
      expect(mathUnitExamReadiness(3, two).ready, isTrue);
      final one = mathUnitExamReadiness(3, (l) => l.lessonNo == 1 ? 1 : 2);
      expect(one.remainingLessons, 1);
      final open = mathUnitExamReadiness(3, none, unlockAll: true);
      expect(open.ready, isTrue);
      expect(open.unlockAll, isTrue);
    });

    test('拓展课（综合与实践）不计入开考条件', () {
      final ext = lessonsOfUnit(3).where((l) => l.extension).toList();
      final r = mathUnitExamReadiness(3, (l) => l.extension ? 0 : 2);
      expect(ext, isNotEmpty);
      expect(r.ready, isTrue);
    });
  });

  group('整场流程（360×640 与 1280×800）', () {
    for (final size in [const Size(360, 640), const Size(1280, 800)]) {
      testWidgets('入口→作答→交卷→结果→补学→换题重考 ${size.width.toInt()}', (t) async {
        await t.binding.setSurfaceSize(size);
        addTearDown(() => t.binding.setSurfaceSize(null));
        final (spec, bank) = await t.runAsync(_load) as (ExamSpec, List<ExamQuestion>);
        final storage = InMemoryProgressStorage();
        var seed = 10;
        String? studied;
        var exited = false;
        await t.pumpWidget(MaterialApp(
          theme: UiTokens.theme(),
          home: MathExamFlow(
            unitNo: 3, title: '第三单元 单元测试', spec: spec, bank: bank,
            userId: UserId('stu-1'), storage: storage,
            readiness: const ExamReadiness(ready: false, remainingLessons: 2),
            onStudyLesson: (l) => studied = l, onExit: () => exited = true,
            seedOf: () => seed++, nowIso: () => '2026-12-30T00:00:00Z',
          ),
        ));
        await t.pumpAndSettle();
        expect(find.textContaining('还有 2 课没学完'), findsOneWidget);
        await t.tap(find.byKey(const Key('exam-start')));
        await t.pumpAndSettle();
        expect(find.text('第 1/20 题'), findsOneWidget);

        // 按标准答案答前 15 题，后 5 题故意答错；全程不出现对错字样。
        final paper = composeExam(
          spec: spec, scope: ExamScope.unit('u03'), bank: bank, seed: 10,
          history: const ExamComposeHistory(),
        );
        for (var i = 0; i < 20; i++) {
          final q = paper.questions[i];
          final want = i < 15 ? q.answers.single : q.options.firstWhere((o) => o != q.answers.single);
          expect(find.text(q.prompt), findsOneWidget, reason: '第 ${i + 1} 题');
          await t.tap(find.text(want));
          await t.pump();
          expect(find.textContaining('正确'), findsNothing);
          if (i < 19) {
            await t.tap(find.byKey(const Key('exam-next')));
            await t.pumpAndSettle();
          }
        }
        await t.tap(find.byKey(const Key('exam-submit')).first);
        await t.pumpAndSettle();
        await t.tap(find.byKey(const Key('exam-confirm-submit')));
        await t.pumpAndSettle();

        // 结果页：分数与自己算的一致，成绩已存本机。
        final expected = scoreExam(
          paper,
          {for (var i = 0; i < 20; i++) paper.questions[i].id: [i < 15 ? paper.questions[i].answers.single : paper.questions[i].options.firstWhere((o) => o != paper.questions[i].answers.single)]},
          spec.defaults,
        );
        expect(find.text('${expected.score} 分'), findsOneWidget);
        final h = await ExamHistoryStore(storage: storage, subject: SubjectCode.math, userId: UserId('stu-1')).load(ExamScope.unit('u03'));
        expect(h.attempts.single.score, expected.score);
        expect(h.draft, isNull);

        // 没掌握的知识点可补学，跳到该知识点所在课。
        final weak = expected.unmasteredKpIds;
        expect(weak, isNotEmpty);
        final kp = spec.unit('u03')!.points.firstWhere((p) => p.kpId == weak.first);
        await t.scrollUntilVisible(find.byKey(Key('exam-study-${weak.first}')), 200, scrollable: find.byType(Scrollable).first);
        await t.ensureVisible(find.byKey(Key('exam-study-${weak.first}')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(Key('exam-study-${weak.first}')));
        expect(studied, kp.lessonId);

        // 换题重考：新卷与上一卷题不同。重考按钮在结果页上半部，先滚回顶部。
        await t.drag(find.byType(Scrollable).first, const Offset(0, 5000));
        await t.pumpAndSettle();
        await t.scrollUntilVisible(find.byKey(const Key('exam-retake')), 200, scrollable: find.byType(Scrollable).first);
        await t.ensureVisible(find.byKey(const Key('exam-retake')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const Key('exam-retake')));
        await t.pumpAndSettle();
        expect(find.text('第 1/20 题'), findsOneWidget);
        final second = composeExam(
          spec: spec, scope: ExamScope.unit('u03'), bank: bank, seed: 11,
          history: ExamComposeHistory(
            recentQuestionIds: {for (final q in paper.questions) q.id},
            wrongKpIds: expected.unmasteredKpIds.toSet(),
          ),
        );
        expect(find.text(second.questions.first.prompt), findsOneWidget);
        expect(second.questions.map((q) => q.id).toSet().intersection(paper.questions.map((q) => q.id).toSet()), isEmpty);
        expect(exited, isFalse);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('作答到一半退出：回入口可继续，答案和题序恢复', (t) async {
      await t.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final (spec, bank) = await t.runAsync(_load) as (ExamSpec, List<ExamQuestion>);
      final storage = InMemoryProgressStorage();
      Widget app() => MaterialApp(
            theme: UiTokens.theme(),
            home: MathExamFlow(
              unitNo: 3, title: 't', spec: spec, bank: bank, userId: UserId('stu-2'), storage: storage,
              readiness: const ExamReadiness(ready: true, remainingLessons: 0),
              onStudyLesson: (_) {}, onExit: () {}, seedOf: () => 42, nowIso: () => 'x',
            ),
          );
      await t.pumpWidget(app());
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('exam-start')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('exam-option-1')));
      await t.pump();
      await t.tap(find.byKey(const Key('exam-next')));
      await t.pumpAndSettle();
      expect(find.text('第 2/20 题'), findsOneWidget);
      // 重新打开页面（模拟退出再进）。
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(app());
      await t.pumpAndSettle();
      expect(find.byKey(const Key('exam-resume')), findsOneWidget);
      await t.tap(find.byKey(const Key('exam-resume')));
      await t.pumpAndSettle();
      expect(find.text('第 2/20 题'), findsOneWidget);
      await t.tap(find.byKey(const Key('exam-prev')));
      await t.pumpAndSettle();
      expect(find.text('已答 1/20'), findsOneWidget);
    });
  });

  group('单元页入口', () {
    Widget page(int unit, {required bool unlockAll, void Function(MathExamLaunch)? open}) => MaterialApp(
          theme: UiTokens.theme(),
          home: Scaffold(
            body: LessonListPage(
              unitNo: unit,
              read: (n, kind) async => kind == LessonStepKind.observe ? File(unitSpecFor(n)!.dataFile!).readAsStringSync() : null,
              awardedKeys: () => const <String>{},
              openStep: (l, k, s, n) {},
              unlockAll: unlockAll,
              openExam: open,
            ),
          ),
        );

    testWidgets('第 3 单元显示「单元测试」，没学完也能点进去并带着还差几课', (t) async {
      MathExamLaunch? got;
      await t.binding.setSurfaceSize(const Size(360, 900));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(page(3, unlockAll: false, open: (l) => got = l));
      await t.pumpAndSettle();
      final card = find.byKey(const Key('math-unit-exam-3'));
      await t.scrollUntilVisible(card, 200, scrollable: find.byType(Scrollable).first);
      expect(find.textContaining('先试试'), findsOneWidget);
      await t.tap(card);
      expect(got, isNotNull);
      expect(got!.unitNo, 3);
      expect(got!.readiness.ready, isFalse);
      expect(got!.readiness.remainingLessons, greaterThan(0));
    });

    testWidgets('全解锁开关打开：就绪，卡片文案不再提示没学完', (t) async {
      MathExamLaunch? got;
      await t.binding.setSurfaceSize(const Size(360, 900));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(page(3, unlockAll: true, open: (l) => got = l));
      await t.pumpAndSettle();
      final card = find.byKey(const Key('math-unit-exam-3'));
      await t.scrollUntilVisible(card, 200, scrollable: find.byType(Scrollable).first);
      expect(find.textContaining('都学会啦'), findsOneWidget);
      await t.tap(card);
      expect(got!.readiness.ready, isTrue);
      expect(got!.readiness.unlockAll, isTrue);
    });

    testWidgets('第 1–7 单元都有单元测试入口（MA-202）', (t) async {
      for (final n in [1, 2, 3, 4, 5, 6, 7]) {
        await t.pumpWidget(page(n, unlockAll: true, open: (_) {}));
        await t.pumpAndSettle();
        expect(find.byKey(Key('math-unit-exam-$n')), findsOneWidget, reason: '第 $n 单元');
      }
    });
  });

  group('期中、期末整场流程（样板）', () {
    Future<(ExamSpec, List<ExamQuestion>)> loadAll() async {
      final spec = await loadMathExamSpec(_read);
      final bank = await loadMathExamBank([1, 2, 3, 4, 5, 6, 7], _read, (n) => unitSpecFor(n)?.dataFile);
      return (spec, bank);
    }

    for (final c in [
      (ExamScope.midterm(), 30, '期中考试', {'u01', 'u02', 'u03', 'u04'}),
      (ExamScope.final_(), 40, '期末考试', {'u01', 'u02', 'u03', 'u04', 'u05', 'u06', 'u07'}),
    ]) {
      testWidgets('${c.$3}：${c.$2} 题 → 交卷 → 评分 → 看错题 → 回去补学 → 换题重考', (t) async {
        await t.binding.setSurfaceSize(const Size(360, 640));
        addTearDown(() => t.binding.setSurfaceSize(null));
        final (spec, bank) = await t.runAsync(loadAll) as (ExamSpec, List<ExamQuestion>);
        final storage = InMemoryProgressStorage();
        var seed = 20;
        String? studied;
        await t.pumpWidget(MaterialApp(
          theme: UiTokens.theme(),
          home: MathExamFlow(
            scope: c.$1, title: c.$3, spec: spec, bank: bank,
            userId: UserId('stu-1'), storage: storage,
            readiness: const ExamReadiness(ready: true, remainingLessons: 0),
            onStudyLesson: (l) => studied = l, onExit: () {},
            seedOf: () => seed++, nowIso: () => '2026-12-30T00:00:00Z',
          ),
        ));
        await t.pumpAndSettle();
        // 开考页 golden（不含随机抽题，画面稳定）。
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/math_exam_intro_${c.$2}.png'));
        await t.tap(find.byKey(const Key('exam-start')));
        await t.pumpAndSettle();
        expect(find.text('第 1/${c.$2} 题'), findsOneWidget);

        final paper = composeExam(spec: spec, scope: c.$1, bank: bank, seed: 20);
        expect(paper.questions.length, c.$2);
        expect(paper.questions.map((q) => q.unitId).toSet(), c.$4);
        // 每个范围内单元至少 1 题；整卷满分 100。
        expect(paper.points.fold<int>(0, (a, b) => a + b), 100);

        // 前 3/4 按标准答案答，其余答错。
        final right = (c.$2 * 3) ~/ 4;
        Map<String, List<String>> given = {};
        for (var i = 0; i < c.$2; i++) {
          final q = paper.questions[i];
          final want = i < right ? q.answers.single : q.options.firstWhere((o) => o != q.answers.single);
          given[q.id] = [want];
          expect(find.text(q.prompt), findsOneWidget, reason: '第 ${i + 1} 题');
          await t.tap(find.text(want));
          await t.pump();
          expect(find.textContaining('答对'), findsNothing);
          expect(find.textContaining('答错'), findsNothing);
          if (i < c.$2 - 1) {
            await t.tap(find.byKey(const Key('exam-next')));
            await t.pumpAndSettle();
          }
        }
        await t.tap(find.byKey(const Key('exam-submit')).first);
        await t.pumpAndSettle();
        await t.tap(find.byKey(const Key('exam-confirm-submit')));
        await t.pumpAndSettle();

        final expected = scoreExam(paper, given, spec.defaults);
        expect(find.text('${expected.score} 分'), findsOneWidget);
        final h = await ExamHistoryStore(storage: storage, subject: SubjectCode.math, userId: UserId('stu-1')).load(c.$1);
        expect(h.attempts.single.score, expected.score);

        // 看错题：每题讲解在结果页里，错题能点开看正确答案。
        expect(expected.items.where((i) => !i.correct), isNotEmpty);
        // 补学：没掌握的点跳到所在课。
        final weak = expected.unmasteredKpIds;
        expect(weak, isNotEmpty);
        final kp = [for (final u in spec.units) ...u.points].firstWhere((p) => p.kpId == weak.first);
        await t.scrollUntilVisible(find.byKey(Key('exam-study-${weak.first}')), 200, scrollable: find.byType(Scrollable).first);
        await t.ensureVisible(find.byKey(Key('exam-study-${weak.first}')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(Key('exam-study-${weak.first}')));
        expect(studied, kp.lessonId);

        // 换题重考：新卷整套换，错过的点优先。
        // 重考按钮在结果页上半部，先滚回顶部。
        await t.drag(find.byType(Scrollable).first, const Offset(0, 5000));
        await t.pumpAndSettle();
        await t.scrollUntilVisible(find.byKey(const Key('exam-retake')), 200, scrollable: find.byType(Scrollable).first);
        await t.ensureVisible(find.byKey(const Key('exam-retake')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const Key('exam-retake')));
        await t.pumpAndSettle();
        expect(find.text('第 1/${c.$2} 题'), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }
  });
}
