import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/lesson_catalog.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';

LessonStep _step(LessonStepKind k, String id) => LessonStep(
  kind: k,
  level: Level(
    id: id,
    stage: Stage.word,
    title: id,
    questions: const [],
    passRate: 0.6,
  ),
);

void main() {
  final lesson = Lesson(
    number: 1,
    steps: [
      _step(LessonStepKind.word, 'lesson-1-word'),
      _step(LessonStepKind.quiz, 'lesson-1-quiz'),
    ],
  );

  test('下一步按 学 → 玩 → 小测 → 完成 推进（EN-T-455）', () {
    final p = Progress();
    LessonNext next() => lessonNext(p, lesson, hasLearnContent: true);
    expect(next(), LessonNext.learn);
    p.markLearned(1);
    expect(next(), LessonNext.play);
    p.record('lesson-1-word', 1);
    expect(next(), LessonNext.quiz);
    p.record('lesson-1-quiz', 1);
    expect(next(), LessonNext.done);
  });

  test('没有学习内容的单元跳过学', () {
    expect(
      lessonNext(Progress(), lesson, hasLearnContent: false),
      LessonNext.play,
    );
  });
}
