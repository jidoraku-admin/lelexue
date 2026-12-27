import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/growth/growth.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

void main() {
  test('2★ 首次发经验，重复不再发；1★ 不发', () {
    var (n, isNew) = const PhysicsGrowth().record(const MasteryGrant('k', 1));
    expect(isNew, isTrue);
    expect(n.xp, 0);
    (n, isNew) = n.record(const MasteryGrant('k', 2));
    expect(n.xp, 10);
    (n, isNew) = n.record(const MasteryGrant('k', 2));
    expect(isNew, isFalse);
    expect(n.xp, 10);
  });

  test('等级曲线 20/30/40', () {
    expect(const PhysicsGrowth(xp: 19).level, 1);
    expect(const PhysicsGrowth(xp: 20).level, 2);
    expect(const PhysicsGrowth(xp: 20).xpInLevel, 0);
    expect(const PhysicsGrowth(xp: 49).level, 2);
    expect(const PhysicsGrowth(xp: 50).level, 3);
  });

  test('持久化往返', () async {
    final repo = PhysicsGrowthRepository(InMemoryProgressStorage(),
        userId: UserId('u'));
    final g = const PhysicsGrowth().record(const MasteryGrant('k', 2)).$1;
    await repo.save(g);
    final back = await repo.load();
    expect(back.xp, 10);
    expect(back.granted, {'k#2'});
  });

  test('发布队列失败保留、成功清空、去重', () async {
    var fail = true;
    final sent = <Map<String, Object?>>[];
    final p = PhysicsMasteryPublisher(
      userId: UserId('u'),
      sender: (m) async {
        if (fail) throw StateError('x');
        sent.add(m);
      },
      now: () => DateTime.utc(2026, 12, 14),
    );
    p.enqueue(const MasteryGrant('physics.g8.v1.u01.k001', 2));
    p.enqueue(const MasteryGrant('physics.g8.v1.u01.k001', 2));
    expect(p.pendingCount, 1);
    expect(await p.flush(), 0);
    fail = false;
    expect(await p.flush(), 1);
    expect(sent.single['subject'], 'physics');
    expect(sent.single['level'], 2);
    expect(p.pendingCount, 0);
  });
}
