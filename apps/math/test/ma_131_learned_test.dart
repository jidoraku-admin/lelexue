import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learned_overview.dart';
import 'package:lelexue_math/progress/math_progress.dart';
import 'package:lelexue_math/xp/xp_ledger.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

// MA-131：学会了／再玩一次更牢（空进度、部分进度、全部学会、无名称、读存储）。
void main() {
  const k1 = 'math.g3.v1.u01.k001';
  const k2 = 'math.g3.v1.u01.k002';
  const k3 = 'math.g3.v1.u01.k003';
  final names = <String, String>{k1: '时间的计算', k2: '时间的计算', k3: '秒的认识'};

  test('空进度', () {
    final r = buildMathLearned(awarded: <String>{}, names: names);
    expect(r.learnedCount, 0);
    expect(r.isEmpty, isTrue);
  });

  test('部分进度：2★ 算学会，仅 1★ 要再玩，同课只列一次', () {
    final r = buildMathLearned(
      awarded: <String>{'$k3|1', '$k3|2', '$k1|1', '$k2|1'},
      names: names,
    );
    expect(r.learnedCount, 1);
    expect(r.replay.map((e) => e.title), ['时间的计算']);
    expect(r.replay.single.lessonRoute, mathLessonRoute);
  });

  test('全部学会', () {
    final r = buildMathLearned(
      awarded: <String>{'$k1|2', '$k2|2', '$k3|2'},
      names: names,
    );
    expect(r.learnedCount, 3);
    expect(r.allLearned, isTrue);
  });

  test('查不到名称的不列、不计', () {
    final r = buildMathLearned(
      awarded: <String>{'math.g3.v1.u09.k001|2', 'math.g3.v1.u09.k002|1'},
      names: names,
    );
    expect(r.isEmpty, isTrue);
  });

  test('provider 读存储；无用户编号返回空；学生编号优先', () async {
    final store = InMemoryProgressStorage();
    await MathProgressRepository(store, userId: UserId('kid1')).save(
      XpLedger.restore(
        config: const XpConfig(),
        xp: 0,
        awarded: <String>{'$k3|2', '$k1|1'},
      ),
    );
    final p = MathLearnedProvider(
      userId: 'other',
      storage: store,
      namesLoader: () => names,
    );
    final r = await p.load(studentId: 'kid1');
    expect(r.learnedCount, 1);
    expect(r.replay.map((e) => e.title), ['时间的计算']);
    final empty = await MathLearnedProvider(
      storage: store,
      namesLoader: () => names,
    ).load();
    expect(empty.isEmpty, isTrue);
  });
}
