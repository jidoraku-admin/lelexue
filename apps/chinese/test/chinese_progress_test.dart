import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/chinese_progress.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

void main() {
  final a = UserId('stu-a');
  final b = UserId('stu-b');
  ProgressKey keyOf(UserId u) => ProgressKey(
    subject: SubjectCode.chinese,
    userId: u,
    scope: 'tongbian.g3a.unit1.progress',
  );

  test('空存储返回空进度', () async {
    final repo = ChineseProgressRepository(
      InMemoryProgressStorage(),
      userId: a,
    );
    expect((await repo.load(1)).completedSteps, isEmpty);
  });

  test('写入后可读回，键为 chinese.<userId>.unit1.progress', () async {
    final s = InMemoryProgressStorage();
    final repo = ChineseProgressRepository(s, userId: a);
    await repo.completeStep(1, 'match');
    await repo.completeStep(1, 'radical');
    expect((await repo.load(1)).completedSteps, {'match', 'radical'});
    expect(keyOf(a).value, 'chinese.stu-a.tongbian.g3a.unit1.progress');
    expect(await s.read(keyOf(a)), isNotNull);
  });

  test('不同 UserId 互不可见', () async {
    final s = InMemoryProgressStorage();
    await ChineseProgressRepository(s, userId: a).completeStep(1, 'match');
    expect(
      (await ChineseProgressRepository(s, userId: b).load(1)).completedSteps,
      isEmpty,
    );
  });

  test('损坏的值按空进度处理，读取时不覆盖，产生新进度后才覆盖', () async {
    final s = InMemoryProgressStorage();
    await s.write(keyOf(a), 'bad-json');
    final repo = ChineseProgressRepository(s, userId: a);
    expect((await repo.load(1)).completedSteps, isEmpty);
    expect(repo.hasCorruptValue, isTrue);
    expect(await s.read(keyOf(a)), 'bad-json');
    await repo.completeStep(1, 'match');
    expect(repo.hasCorruptValue, isFalse);
    expect((await repo.load(1)).completedSteps, {'match'});
  });

  test('版本不符或类型错误视为损坏', () {
    expect(
      ChineseProgress.tryParse('{"version":2,"completedSteps":[]}'),
      isNull,
    );
    expect(
      ChineseProgress.tryParse('{"version":1,"completedSteps":[1]}'),
      isNull,
    );
  });
}
