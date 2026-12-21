import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/knowledge_points.dart';
import 'package:lelexue_physics/growth_export.dart';
import 'package:lelexue_physics/review/review_loader.dart';
import 'package:lelexue_physics/review/review_schedule_book.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'support/knowledge_fixture.dart';

// PH-IN-33：成长一页导出（名称表、总数、待复习数）。
void main() {
  final today = DateTime(2026, 12, 21);

  test('名称表与总数来自内容包，查不到名称的不导出', () {
    final real = PhysicsGrowthExport(table: knowledgeTable, storage: InMemoryProgressStorage());
    expect(real.totalKnowledgePoints, knowledgeTable.points.length);
    expect(real.names.length, knowledgeTable.points.length);
    final p = knowledgeTable.points.first;
    expect(real.names[p.id], p.name);

    final fake = KnowledgePointTable([
      const KnowledgePoint(id: 'a', unit: 'ch01', name: '甲'),
      const KnowledgePoint(id: 'b', unit: 'ch01', name: ' '),
    ]);
    final e = PhysicsGrowthExport(table: fake, storage: InMemoryProgressStorage());
    expect(e.names.keys, ['a']);
    expect(e.totalKnowledgePoints, 2);
  });

  test('无调度记录时待复习数为 0', () async {
    final e = PhysicsGrowthExport(
        table: knowledgeTable, storage: InMemoryProgressStorage(), now: () => today);
    expect(await e.dueCount('u1'), 0);
    expect(await e.dueCount(''), 0);
  });

  test('读本科调度簿：到期的计入，未到期的不计，按用户隔离', () async {
    final storage = InMemoryProgressStorage();
    final book = PhysicsReviewBook()
      ..registerMastered('kp-old', DateTime(2026, 12, 1))
      ..registerMastered('kp-new', today);
    await ReviewBookRepository(storage, userId: UserId('u1')).save(book);
    final e = PhysicsGrowthExport(table: knowledgeTable, storage: storage, now: () => today);
    expect(await e.dueCount('u1'), book.planToday(today).knowledgePointIds.length);
    expect(await e.dueCount('u1'), 1);
    expect(await e.dueCount('u2'), 0);
  });
}
