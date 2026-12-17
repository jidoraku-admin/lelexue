// PH-IN-25：进度与掌握记录 scope 带版本与册，旧键兼容并迁移。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/chapter_progress.dart';
import 'package:lelexue_physics/growth/growth.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

ProgressKey _k(UserId u, String scope) =>
    ProgressKey(subject: SubjectCode.physics, userId: u, scope: scope);

void main() {
  final user = UserId('scope-student');

  test('章节进度：旧键数据迁移到新键，旧键保留', () async {
    final s = InMemoryProgressStorage();
    await ChapterProgressRepository(
      s,
      userId: user,
    ).save(const ChapterProgress().withBoss(1));
    final repo = ChapterProgressRepository(
      s,
      userId: user,
      scopeSuffix: 'ed1.v1',
    );
    expect((await repo.load()).bosses, {1});
    expect(await s.read(_k(user, 'chapters.ed1.v1')), isNotNull);
    expect(await s.read(_k(user, 'chapters')), isNotNull);
  });

  test('章节进度：新键优先，不同册互不串', () async {
    final s = InMemoryProgressStorage();
    final a = ChapterProgressRepository(s, userId: user, scopeSuffix: 'e.a');
    final b = ChapterProgressRepository(s, userId: user, scopeSuffix: 'e.b');
    await a.save(const ChapterProgress().withBoss(2));
    expect((await b.load()).bosses, isEmpty);
    expect((await a.load()).bosses, {2});
  });

  test('非默认册（legacy=false）不继承旧键', () async {
    final s = InMemoryProgressStorage();
    await ChapterProgressRepository(
      s,
      userId: user,
    ).save(const ChapterProgress().withBoss(1));
    final repo = ChapterProgressRepository(
      s,
      userId: user,
      scopeSuffix: 'e.b',
      legacy: false,
    );
    expect((await repo.load()).bosses, isEmpty);
  });

  test('掌握记录：旧键迁移，各册分开', () async {
    final s = InMemoryProgressStorage();
    final old = PhysicsGrowthRepository(s, userId: user);
    await old.save(const PhysicsGrowth().record(const MasteryGrant('k', 2)).$1);
    final a = PhysicsGrowthRepository(s, userId: user, scopeSuffix: 'e.a');
    expect((await a.load()).xp, 10);
    final b = PhysicsGrowthRepository(
      s,
      userId: user,
      scopeSuffix: 'e.b',
      legacy: false,
    );
    expect((await b.load()).xp, 0);
  });
}
