import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:lelexue_math/progress/math_progress.dart';
import 'package:lelexue_math/unlock/island_unlock.dart';
import 'package:lelexue_math/xp/xp_ledger.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

class _FailingStorage extends InMemoryProgressStorage {
  @override
  Future<void> write(ProgressKey key, String value) async =>
      throw StateError('x');
}

void main() {
  final a = UserId('stu-a');
  final b = UserId('stu-b');
  ProgressKey keyOf(UserId u) =>
      ProgressKey(subject: SubjectCode.math, userId: u, scope: 'progress');

  test('空存储返回空进度', () async {
    final p = await MathProgressRepository(
      InMemoryProgressStorage(),
      userId: a,
    ).load();
    expect(p.xp, 0);
    expect(p.awarded, isEmpty);
  });

  test('跨会话：新账本恢复经验、等级与岛屿解锁，已发放的不重复给', () async {
    final s = InMemoryProgressStorage();
    final ledger = XpLedger.restore(xp: 60, awarded: {'k001|1', 'k002|1'});
    expect(await MathProgressRepository(s, userId: a).save(ledger), isTrue);
    expect(keyOf(a).value, 'math.stu-a.progress');
    expect(await s.read(keyOf(a)), isNotNull);

    final restored = (await MathProgressRepository(
      s,
      userId: a,
    ).load()).toLedger();
    expect(restored.xp, 60);
    expect(restored.level, 3);
    expect(const IslandUnlockTable().isUnlocked(2, restored.level), isTrue);
    expect(restored.awardedKeys, {'k001|1', 'k002|1'});
    expect(
      restored.award([
        const MasteryDraft(
          knowledgePointId: 'k001',
          level: 1,
          attempts: 3,
          correct: 3,
        ),
      ]),
      0,
    );
  });

  test('不同 UserId 互不可见', () async {
    final s = InMemoryProgressStorage();
    await MathProgressRepository(
      s,
      userId: a,
    ).save(XpLedger.restore(xp: 10, awarded: {'k001|1'}));
    expect((await MathProgressRepository(s, userId: b).load()).xp, 0);
  });

  test('损坏值按空进度处理，读取不覆盖，保存后才覆盖', () async {
    final s = InMemoryProgressStorage();
    await s.write(keyOf(a), 'bad');
    final repo = MathProgressRepository(s, userId: a);
    expect((await repo.load()).xp, 0);
    expect(repo.hasCorruptValue, isTrue);
    expect(await s.read(keyOf(a)), 'bad');
    await repo.save(XpLedger());
    expect(repo.hasCorruptValue, isFalse);
  });

  test('版本不符、负经验或类型错误视为损坏', () {
    expect(MathProgress.tryParse('{"version":2,"xp":0,"awarded":[]}'), isNull);
    expect(MathProgress.tryParse('{"version":1,"xp":-1,"awarded":[]}'), isNull);
    expect(MathProgress.tryParse('{"version":1,"xp":0,"awarded":[1]}'), isNull);
  });

  test('写入失败不抛出', () async {
    expect(
      await MathProgressRepository(
        _FailingStorage(),
        userId: a,
      ).save(XpLedger()),
      isFalse,
    );
  });
}
