// CH-16-b：语文学习进度与共通 S-38 联调（学科存储，决定 0031 第 1 条）。
// 每个「会话」都新建仓库，只共用同一个存储，模拟关闭应用后重新打开。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/chinese_progress.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

class _ReadFailingStorage extends InMemoryProgressStorage {
  @override
  Future<String?> read(ProgressKey key) async => throw StateError('x');
}

class _WriteFailingStorage extends InMemoryProgressStorage {
  @override
  Future<void> write(ProgressKey key, String value) async =>
      throw StateError('x');
}

ChineseProgressRepository _open(ProgressStorage s, UserId u) =>
    ChineseProgressRepository(s, userId: u);

void main() {
  final a = UserId('stu-a');
  final b = UserId('stu-b');

  test('多个会话累计：已完成步骤只增不减', () async {
    final s = InMemoryProgressStorage();
    var seen = <String>{};
    for (final step in ['match', 'radical', 'wordchain', 'reading']) {
      final repo = _open(s, a);
      final before = (await repo.load(1)).completedSteps;
      expect(before, seen);
      seen = (await repo.completeStep(1, step)).completedSteps;
      expect(seen.containsAll(before), isTrue);
    }
    expect((await _open(s, a).load(1)).completedSteps, {
      'match',
      'radical',
      'wordchain',
      'reading',
    });
  });

  test('重开后重复完成同一步骤不产生重复', () async {
    final s = InMemoryProgressStorage();
    await _open(s, a).completeStep(1, 'match');
    final again = await _open(s, a).completeStep(1, 'match');
    expect(again.completedSteps, {'match'});
  });

  test('不同单元分别存储，互不覆盖', () async {
    final s = InMemoryProgressStorage();
    await _open(s, a).completeStep(1, 'match');
    await _open(s, a).completeStep(2, 'radical');
    expect((await _open(s, a).load(1)).completedSteps, {'match'});
    expect((await _open(s, a).load(2)).completedSteps, {'radical'});
  });

  test('两个学生交替使用同一存储，进度互不串', () async {
    final s = InMemoryProgressStorage();
    await _open(s, a).completeStep(1, 'match');
    expect((await _open(s, b).load(1)).completedSteps, isEmpty);
    await _open(s, b).completeStep(1, 'radical');
    expect((await _open(s, a).load(1)).completedSteps, {'match'});
    expect((await _open(s, b).load(1)).completedSteps, {'radical'});
  });

  test('含点号与中文的 UserId 经共通编码后仍可跨会话读回', () async {
    final s = InMemoryProgressStorage();
    final u = UserId('小明.v2');
    await _open(s, u).completeStep(1, 'match');
    expect((await _open(s, u).load(1)).completedSteps, {'match'});
    final key = ProgressKey(
      subject: SubjectCode.chinese,
      userId: u,
      scope: 'tongbian.g3a.unit1.progress',
    );
    expect(key.value.startsWith('chinese.'), isTrue);
    expect(await s.read(key), isNotNull);
  });

  test('同一 UserId 写其他学科的键，不影响语文进度', () async {
    final s = InMemoryProgressStorage();
    final other = ProgressKey(
      subject: SubjectCode.math,
      userId: a,
      scope: 'progress',
    );
    await s.write(other, 'math-data');
    await _open(s, a).completeStep(1, 'match');
    expect(await s.read(other), 'math-data');
    expect((await _open(s, a).load(1)).completedSteps, {'match'});
  });

  test('读取失败按空进度处理且不抛出', () async {
    final p = await _open(_ReadFailingStorage(), a).load(1);
    expect(p.completedSteps, isEmpty);
  });

  test('写入失败不抛出，返回本次最新进度，存储保持原值', () async {
    final s = _WriteFailingStorage();
    final next = await _open(s, a).completeStep(1, 'match');
    expect(next.completedSteps, {'match'});
    expect((await _open(s, a).load(1)).completedSteps, isEmpty);
  });

  test('损坏值在新进度写入后恢复，下一会话读到新值', () async {
    final s = InMemoryProgressStorage();
    final key = ProgressKey(
      subject: SubjectCode.chinese,
      userId: a,
      scope: 'tongbian.g3a.unit1.progress',
    );
    await s.write(key, 'bad-json');
    await _open(s, a).completeStep(1, 'match');
    final next = _open(s, a);
    expect((await next.load(1)).completedSteps, {'match'});
    expect(next.hasCorruptValue, isFalse);
  });
}
