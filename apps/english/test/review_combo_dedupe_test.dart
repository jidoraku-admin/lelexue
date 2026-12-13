import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';

// 组合去重接入复习关（EN-T-211，WBS 10.3）。
Unit unit() => Unit(
  code: 'english.g3.v1.u1',
  title: 'Unit 1',
  scenario: '',
  characters: const [],
  words: const [],
  knowledgePoints: const [],
  validation: 'passed',
  levels: [
    Level(
      id: 'w',
      stage: Stage.word,
      title: 'w',
      passRate: 0.5,
      questions: [
        for (var i = 0; i < 12; i++)
          Question(
            id: 'q$i',
            prompt: 'p$i',
            options: const ['a', 'b'],
            answer: 0,
            explanation: 'e',
          ),
      ],
    ),
    const Level(
      id: 'boss',
      stage: Stage.boss,
      title: 'b',
      passRate: 0.8,
      questions: [],
    ),
  ],
);

void main() {
  List<String> reviewIds(Progress p, Unit u) => p
      .path(u)
      .firstWhere((l) => l.stage == Stage.review)
      .questions
      .map((q) => q.id)
      .toList();

  test('连续两次复习的题目组合不完全相同', () {
    final u = unit();
    final p = Progress();
    final first = reviewIds(p, u);
    p.lastReviewIds.addAll(first);
    final second = reviewIds(p, u);
    expect(second.length, first.length);
    expect(second.toSet() == first.toSet(), isFalse);
  });

  test('lastReviewIds 随进度保存与读取', () {
    final p = Progress()..lastReviewIds.addAll(['a', 'b']);
    expect(Progress.fromJson(p.toJson()).lastReviewIds, ['a', 'b']);
  });
}
