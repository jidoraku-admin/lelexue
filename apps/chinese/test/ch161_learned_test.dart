import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/chinese_growth.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/growth_export.dart';
import 'package:lelexue_chinese/learned_overview.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

void main() {
  const a = 'chinese.g3.v1.u01.k101';
  const b = 'chinese.g3.v1.u01.k102';
  const c = 'chinese.g3.v1.u01.k103';
  final names = {a: '课一（识字）', b: '课二（识字）', c: '课三（识字）'};
  const ans = AnswerRecord(correct: true);

  ChineseGrowth g(Map<String, int> stars, {Set<String> answered = const {}}) =>
      ChineseGrowth(states: {
        for (final e in stars.entries)
          e.key: KnowledgeState(
            stars: e.value,
            answers: answered.contains(e.key) ? [ans] : const [],
          ),
      });

  test('空进度：0 个学会、无再玩', () {
    final r = buildChineseLearned(growth: ChineseGrowth(), names: names);
    expect(r.learnedCount, 0);
    expect(r.replay, isEmpty);
    expect(r.isEmpty, isTrue);
  });

  test('部分进度：2★ 算学会；作答未到 2★ 与到期的进再玩，直达语文入口', () {
    final r = buildChineseLearned(
      growth: g({a: 2, b: 1, c: 3}, answered: {b}),
      names: names,
      dueIds: {c},
    );
    expect(r.learnedCount, 2);
    expect(r.replay.map((e) => e.id), [b, c]);
    expect(r.replay.first.title, '课二（识字）');
    expect(r.replay.every((e) => e.lessonRoute == '/subjects/chinese'), isTrue);
  });

  test('全部学会', () {
    final r = buildChineseLearned(growth: g({a: 2, b: 3, c: 2}), names: names);
    expect(r.learnedCount, 3);
    expect(r.allLearned, isTrue);
  });

  test('没有名称的知识点不计入', () {
    final r = buildChineseLearned(
      growth: g({'chinese.g3.v1.u09.k900': 3}),
      names: names,
    );
    expect(r.learnedCount, 0);
  });

  test('provider 读本机存储；空用户返回空', () async {
    final s = InMemoryProgressStorage();
    await ChineseGrowthRepository(s, userId: UserId('u1')).save(g({a: 2}));
    final export = ChineseGrowthExport(
      knowledgePointNames: names,
      publishedCount: 3,
      dueCount: (_) async => 0,
    );
    Future<ChineseGrowthExport> loader() async => export;
    final p = ChineseLearnedProvider(
      userId: 'u1',
      storage: s,
      today: () => DateTime(2026, 12, 26),
      exportLoader: loader,
    );
    expect((await p.load()).learnedCount, 1);
    final empty = ChineseLearnedProvider(storage: s, exportLoader: loader);
    expect((await empty.load()).isEmpty, isTrue);
  });
}
