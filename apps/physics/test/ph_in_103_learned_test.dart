import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/growth/growth.dart';
import 'package:lelexue_physics/learned_overview.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

// PH-IN-103：学会了／再玩一次更牢（空进度、部分进度、全部学会、无名称、读存储）。
void main() {
  final names = {'a': '速度', 'b': '参照物', 'c': '平均速度'};
  PhysicsGrowth g(List<String> keys) => PhysicsGrowth(granted: keys.toSet());

  test('空进度：没学会也没有要再玩的', () {
    final r = buildPhysicsLearned(growth: const PhysicsGrowth(), names: names);
    expect(r.learnedCount, 0);
    expect(r.isEmpty, isTrue);
  });

  test('部分进度：2★ 算学会，仅 1★ 要再玩，直达物理入口', () {
    final r = buildPhysicsLearned(growth: g(['a#1', 'a#2', 'b#1']), names: names);
    expect(r.learnedCount, 1);
    expect(r.replay.map((e) => e.id), ['b']);
    expect(r.replay.single.title, '参照物');
    expect(r.replay.single.lessonRoute, physicsLessonRoute);
  });

  test('到期复习的已学会知识点再玩一次更牢', () {
    final r = buildPhysicsLearned(
        growth: g(['a#2', 'b#2']), names: names, dueIds: {'b', 'x'});
    expect(r.learnedCount, 2);
    expect(r.replay.map((e) => e.id), ['b']);
  });

  test('全部学会', () {
    final r =
        buildPhysicsLearned(growth: g(['a#2', 'b#2', 'c#2']), names: names);
    expect(r.learnedCount, 3);
    expect(r.allLearned, isTrue);
  });

  test('查不到名称的不列、不计', () {
    final r = buildPhysicsLearned(growth: g(['z#2', 'y#1']), names: names);
    expect(r.isEmpty, isTrue);
  });

  test('provider 读存储；无用户编号返回空；学生编号优先', () async {
    final store = InMemoryProgressStorage();
    await PhysicsGrowthRepository(store, userId: UserId('kid1'))
        .save(g(['a#2', 'b#1']));
    Future<Map<String, String>> loader() async => names;
    final p = PhysicsLearnedProvider(
        userId: 'other', storage: store, namesLoader: loader);
    final r = await p.load(studentId: 'kid1');
    expect(r.learnedCount, 1);
    expect(r.replay.map((e) => e.id), ['b']);
    final empty =
        await PhysicsLearnedProvider(storage: store, namesLoader: loader).load();
    expect(empty.isEmpty, isTrue);
  });
}
