// 英语考试：每个范围（6 个单元、期中、期末）从题库按题目编号取标准答案，整场点完，必须 100 分。
// 含听音题（录音关掉，只验作答与评分；录音文件另有 english_exam_listening_test 与 audio_index 检查）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/exam/english_exam_data.dart';
import 'package:lelexue_english/exam/english_exam_flow.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart';
import 'package:shared/progress/progress_store.dart';

Future<String> _read(String f) async => File(f).readAsStringSync();

void main() {
  SpeechPlayer.enabled = false;
  final cases = <(ExamScope, String)>[
    for (var n = 1; n <= 6; n++) (ExamScope.unit('u0$n'), '第 $n 单元 单元测试'),
    (ExamScope.midterm(), '期中测试'),
    (ExamScope.final_(), '期末测试'),
  ];
  for (final c in cases) {
    for (final size in const [Size(360, 640), Size(1280, 800)]) {
      testWidgets('${c.$2}（${size.width.toInt()}）：全按标准答案作答 → 100 分，没有补学项', (t) async {
        await t.binding.setSurfaceSize(size);
        addTearDown(() => t.binding.setSurfaceSize(null));
        final spec = await t.runAsync(() => loadEnglishExamSpec(_read)) as ExamSpec;
        final bank = await t.runAsync(() => loadEnglishExamBank([1, 2, 3, 4, 5, 6], _read)) as List<ExamQuestion>;
        final storage = InMemoryProgressStorage();
        const seed = 7;
        await t.pumpWidget(MaterialApp(
          home: EnglishExamFlow(
            scope: c.$1, title: c.$2, spec: spec, bank: bank,
            userId: UserId('stu-full'), storage: storage,
            readiness: const ExamReadiness(ready: true, remainingLessons: 0),
            onStudyLesson: (_) {}, onExit: () {},
            seedOf: () => seed, nowIso: () => '2026-12-30T00:00:00Z',
          ),
        ));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const Key('exam-start')));
        await t.pumpAndSettle();

        final paper = composeExam(spec: spec, scope: c.$1, bank: bank, seed: seed, history: const ExamComposeHistory());
        final n = paper.questions.length;
        expect(find.text('第 1/$n 题'), findsOneWidget);
        for (var i = 0; i < n; i++) {
          final q = paper.questions[i];
          // 题干可能和某个选项同文，用答题区里的选项：先点选项文字，找不到唯一时点最后一个匹配。
          final opt = find.text(q.answers.single);
          expect(opt, findsWidgets, reason: '第 ${i + 1} 题 ${q.id} 找不到答案选项');
          await t.tap(opt.last);
          await t.pump();
          if (i < n - 1) {
            await t.tap(find.byKey(const Key('exam-next')));
            await t.pumpAndSettle();
          }
        }
        await t.tap(find.byKey(const Key('exam-submit')).first);
        await t.pumpAndSettle();
        await t.tap(find.byKey(const Key('exam-confirm-submit')));
        await t.pumpAndSettle();

        final h = await ExamHistoryStore(storage: storage, subject: SubjectCode.english, userId: UserId('stu-full')).load(c.$1);
        expect(h.attempts.single.score, 100, reason: '${c.$2} 全对应为 100 分');
        expect(find.text('100 分'), findsOneWidget);
        expect(find.text('回去补学'), findsNothing);
      });
    }
  }
}
