import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/spaced_review.dart';
import 'package:lelexue_english/growth_export.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('名称表来自内容包，且不含空名称', () async {
    final names = await englishKnowledgePointNames();
    expect(names['english.g3.pep.u01.k001'], '打招呼与道别');
    expect(names.values.every((n) => n.trim().isNotEmpty), isTrue);
    expect(await englishKnowledgePointTotal(), names.length);
  });

  test('无调度记录时待复习数为 0', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await englishDueCount('u1'), 0);
    expect(await dueCount('u1'), 0);
  });

  test('只统计已到期的调度', () async {
    SharedPreferences.setMockInitialValues({});
    final day = DateTime(2026, 12, 21);
    final progress = Progress(
      reviews: [
        ReviewSchedule(knowledgePointId: 'a', dueDay: day),
        ReviewSchedule(
          knowledgePointId: 'b',
          dueDay: day.add(const Duration(days: 1)),
        ),
      ],
    );
    await const ProgressStore(unitCode: 'Unit 1').save(progress);
    expect(await englishDueCount('u1', now: day), 1);
    expect(
      await englishDueCount('u1', now: day.add(const Duration(days: 1))),
      2,
    );
  });

  // S-81-m：服务端要应用题 5 题达标才有 2★ 事件，首页卡用本机已作答的知识点数补上。
  test('已开始学的知识点数：作答过的与已掌握的按名称表内 id 去重', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await englishStartedCount('u1'), 0);
    final id = 'english.g3.pep.u01.k001';
    final progress = Progress(
      attempts: [
        QuestionAttempt(
          questionId: 'q1',
          knowledgePointId: id,
          levelId: 'l1',
          correct: true,
          answeredAt: DateTime.utc(2026, 12, 28),
        ),
        QuestionAttempt(
          questionId: 'q2',
          knowledgePointId: id,
          levelId: 'l1',
          correct: false,
          answeredAt: DateTime.utc(2026, 12, 28),
        ),
        // 名称表里没有的不计入。
        QuestionAttempt(
          questionId: 'q3',
          knowledgePointId: 'not.in.names',
          levelId: 'l1',
          correct: true,
          answeredAt: DateTime.utc(2026, 12, 28),
        ),
      ],
    );
    await const ProgressStore(unitCode: 'Unit 1').save(progress);
    expect(await englishStartedCount('u1'), 1);
  });

  test('词卡拖拼等玩法只记星不记逐题作答：拿过星的课也算已开始，同一课多步骤只算一次', () async {
    SharedPreferences.setMockInitialValues({});
    final progress = Progress(
      stars: {
        'lesson-1-word': 3,
        'lesson-1-listen': 3,
        'lesson-2-word': 0, // 没拿星不算
        'boss': 2, // 不是课步骤，不算
      },
    );
    await const ProgressStore(unitCode: 'Unit 1').save(progress);
    expect(await englishStartedCount('u1'), 1);
  });
}
