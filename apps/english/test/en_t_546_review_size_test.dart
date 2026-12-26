import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';

// EN-T-546：复习关错题不足 6 题时用单元词汇补满，不再 1 个错题只答 1 题就给 3 星。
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
  test('只有 1 个错题时复习关仍是 6 题，错题排第一', () {
    final p = Progress()..missed.add('q3');
    final review = p.path(unit()).firstWhere((l) => l.stage == Stage.review);
    expect(review.questions.length, 6);
    expect(review.questions.first.id, 'q3');
    expect({for (final q in review.questions) q.id}.length, 6);
  });

  test('没有错题时仍是 6 题；错题多于 6 题时全部保留', () {
    final none = Progress()
        .path(unit())
        .firstWhere((l) => l.stage == Stage.review);
    expect(none.questions.length, 6);
    final many = Progress()..missed.addAll([for (var i = 0; i < 8; i++) 'q$i']);
    final r = many.path(unit()).firstWhere((l) => l.stage == Stage.review);
    expect(r.questions.length, 8);
  });
}
