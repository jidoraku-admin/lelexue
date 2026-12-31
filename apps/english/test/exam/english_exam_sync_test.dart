// 英语考试接上成绩同步（决定 0099）：交卷后上传，换设备（空存储）取回后成绩在本机旧键下可读。
import 'dart:convert';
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
  testWidgets('英语单元测试交卷：成绩传到服务端（不含作答），新设备取回', (t) async {
    await t.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final spec = await t.runAsync(() => loadEnglishExamSpec(_read)) as ExamSpec;
    final bank = await t.runAsync(() => loadEnglishExamBank([1, 2, 3, 4, 5, 6], _read)) as List<ExamQuestion>;
    final scope = ExamScope.unit('u01');
    final server = <String, Map<String, Object?>>{};
    final posts = <String>[];
    Future<({int status, String body})> http(String m, Uri u, Map<String, String> h, String? b) async {
      if (m == 'POST') {
        posts.add(b!);
        final j = jsonDecode(b) as Map<String, dynamic>;
        server[j['unit'] as String] = Map<String, Object?>.from(j['progress'] as Map);
        return (status: 200, body: '{}');
      }
      return (
        status: 200,
        body: jsonEncode([for (final e in server.entries) {'unit': e.key, 'progress': e.value, 'updatedAt': '2026-12-31T00:00:00Z'}]),
      );
    }

    ExamSync mk(ProgressStorage st) => ExamSync(
          storage: st, subject: SubjectCode.english, userId: UserId('stu-sync'), bookId: spec.bookId,
          baseUrl: Uri.parse('https://api.test'), http: http, tokenOf: () => 'tok',
          bookScopedKeys: false, syncWeak: false,
        );
    final storage = InMemoryProgressStorage();
    const seed = 7;
    await t.pumpWidget(MaterialApp(
      home: EnglishExamFlow(
        scope: scope, title: '单元测试', spec: spec, bank: bank,
        userId: UserId('stu-sync'), storage: storage,
        readiness: const ExamReadiness(ready: true, remainingLessons: 0),
        onStudyLesson: (_) {}, onExit: () {},
        seedOf: () => seed, nowIso: () => '2026-12-31T00:00:00Z',
        sync: mk(storage),
      ),
    ));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('exam-start')));
    await t.pumpAndSettle();
    final paper = composeExam(spec: spec, scope: scope, bank: bank, seed: seed, history: const ExamComposeHistory());
    final n = paper.questions.length;
    for (var i = 0; i < n; i++) {
      await t.tap(find.text(paper.questions[i].answers.single).last);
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

    expect(server.keys, ['english-exam:u01']);
    final att = (server['english-exam:u01']!['attempts'] as List).single as Map;
    expect(att['s'], 100);
    expect(posts.single, isNot(contains('answers')));
    expect(posts.single, isNot(contains('seed')));

    final other = InMemoryProgressStorage();
    await mk(other).pull();
    final h = await ExamHistoryStore(storage: other, subject: SubjectCode.english, userId: UserId('stu-sync')).load(scope);
    expect(h.latest!.score, 100);
    expect(h.latest!.kp, isNotEmpty, reason: '各知识点对错随成绩同步，没掌握的点换设备后仍可得');
  });
}
