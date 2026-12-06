// MA-12-b：跨会话读写解锁与等级的联调测试（与共通 S-38 联调，数学-32）。
// 每个「会话」都新建仓库与账本，只共用同一个存储，模拟关闭应用后重新打开。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:lelexue_math/progress/math_progress.dart';
import 'package:lelexue_math/unlock/island_unlock.dart';
import 'package:lelexue_math/xp/xp_ledger.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

class _ReadFailingStorage extends InMemoryProgressStorage {
  @override
  Future<String?> read(ProgressKey key) async => throw StateError('x');
}

MasteryDraft _draft(String k) =>
    MasteryDraft(knowledgePointId: k, level: 1, attempts: 3, correct: 3);

Future<XpLedger> _open(ProgressStorage s, UserId u) async =>
    (await MathProgressRepository(s, userId: u).load()).toLedger();

void main() {
  final a = UserId('stu-a');
  final b = UserId('stu-b');
  const table = IslandUnlockTable();

  test('四个会话累计：经验只增不减，等级与解锁按累计推出', () async {
    final s = InMemoryProgressStorage();
    var lastXp = -1;
    for (final k in ['k001', 'k002', 'k003', 'k004']) {
      final ledger = await _open(s, a);
      expect(ledger.xp, greaterThanOrEqualTo(lastXp));
      ledger.award([_draft(k)]);
      expect(await MathProgressRepository(s, userId: a).save(ledger), isTrue);
      lastXp = ledger.xp;
    }
    final fin = await _open(s, a);
    expect(fin.xp, lastXp);
    expect(fin.awardedKeys, {'k001|1', 'k002|1', 'k003|1', 'k004|1'});
    expect(table.isUnlocked(2, fin.level), fin.level >= 2);
    expect(table.unlockedAt(fin.level).contains(1), isTrue);
  });

  test('重开后重复掌握同一知识点不再发经验', () async {
    final s = InMemoryProgressStorage();
    final first = await _open(s, a);
    first.award([_draft('k001')]);
    await MathProgressRepository(s, userId: a).save(first);

    final second = await _open(s, a);
    expect(second.award([_draft('k001')]), 0);
    expect(second.xp, first.xp);
  });

  test('已解锁的第 2 岛在重开后保持解锁', () async {
    final s = InMemoryProgressStorage();
    final ledger = XpLedger.restore(xp: 60, awarded: {'k001|1'});
    expect(table.isUnlocked(2, ledger.level), isTrue);
    await MathProgressRepository(s, userId: a).save(ledger);
    final back = await _open(s, a);
    expect(table.isUnlocked(2, back.level), isTrue);
    expect(back.level, ledger.level);
  });

  test('两个学生交替使用同一存储，进度互不串', () async {
    final s = InMemoryProgressStorage();
    final la = await _open(s, a);
    la.award([_draft('k001')]);
    await MathProgressRepository(s, userId: a).save(la);

    final lb = await _open(s, b);
    expect(lb.xp, 0);
    expect(lb.awardedKeys, isEmpty);
    lb.award([_draft('k002')]);
    await MathProgressRepository(s, userId: b).save(lb);

    expect((await _open(s, a)).awardedKeys, {'k001|1'});
    expect((await _open(s, b)).awardedKeys, {'k002|1'});
  });

  test('同一 UserId 写其他学科的键，不影响数学进度', () async {
    final s = InMemoryProgressStorage();
    final other = ProgressKey(
      subject: SubjectCode.english,
      userId: a,
      scope: 'progress',
    );
    await s.write(other, 'english-data');
    await MathProgressRepository(
      s,
      userId: a,
    ).save(XpLedger.restore(xp: 10, awarded: {'k001|1'}));
    expect(await s.read(other), 'english-data');
    expect((await _open(s, a)).xp, 10);
  });

  test('读取失败按空进度处理且不抛出', () async {
    final p = await MathProgressRepository(
      _ReadFailingStorage(),
      userId: a,
    ).load();
    expect(p.xp, 0);
    expect(p.awarded, isEmpty);
  });

  test('损坏值在保存后恢复，下一会话读到新值', () async {
    final s = InMemoryProgressStorage();
    final key = ProgressKey(
      subject: SubjectCode.math,
      userId: a,
      scope: 'progress',
    );
    await s.write(key, '{oops');
    final repo = MathProgressRepository(s, userId: a);
    final ledger = (await repo.load()).toLedger();
    expect(ledger.xp, 0);
    ledger.award([_draft('k001')]);
    expect(await repo.save(ledger), isTrue);
    expect((await _open(s, a)).awardedKeys, {'k001|1'});
  });
}
