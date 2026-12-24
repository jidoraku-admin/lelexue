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
}
