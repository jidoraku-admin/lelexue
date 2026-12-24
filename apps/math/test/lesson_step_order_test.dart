// MA-95：有 mainGame 的课，操作玩法排第一，选择题降到最后；不删步骤。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_pages.dart';

LessonSpec _l({String? game}) => LessonSpec(
  unitNo: 3,
  lessonNo: 2,
  name: 'l',
  kps: const ['k001'],
  kpPrefix: 'math.g3.v1',
  mainGame: game,
);

void main() {
  const steps = [
    LessonStepKind.observe,
    LessonStepKind.apply,
    LessonStepKind.length,
    LessonStepKind.ruler,
  ];

  test('有 mainGame：主玩法第一，选择题垫底，步骤一个不少', () {
    final o = orderStepsForLesson(_l(game: 'ruler'), steps);
    expect(o, [
      LessonStepKind.ruler,
      LessonStepKind.length,
      LessonStepKind.observe,
      LessonStepKind.apply,
    ]);
    expect(o.toSet(), steps.toSet());
  });

  test('没有 mainGame、名称不认识、本课无此步：顺序不变', () {
    expect(orderStepsForLesson(_l(), steps), steps);
    expect(orderStepsForLesson(_l(game: 'nope'), steps), steps);
    expect(orderStepsForLesson(_l(game: 'net'), steps), steps);
  });

  test('mainGame 指向选择题步骤不算操作玩法', () {
    expect(orderStepsForLesson(_l(game: 'apply'), steps), steps);
  });
}
