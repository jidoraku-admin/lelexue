import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/chapter_progress.dart';
import 'package:lelexue_physics/core/lessons.dart';
import 'package:lelexue_physics/core/slice_progress.dart';

// PH-IN-10：按课进度键（chNN-lM），旧进度映射到课且不丢。
void main() {
  test('课键格式', () {
    expect(lessonKey(1, 3), 'ch01-l3');
    expect(lessonStepKey(2, 4, 'x'), 'ch02-l4:x');
  });

  test('旧进度 P1–P4 映射到第一章各课', () {
    const p = ChapterProgress(
      slices: {SliceLevel.p1, SliceLevel.p2, SliceLevel.p3, SliceLevel.p4},
    );
    expect(p.lessonStepCount(1, 1), 1);
    expect(p.lessonStepCount(1, 2), 1);
    expect(p.lessonStepCount(1, 3), 2);
    expect(p.lessonStepCount(1, 4), 0);
  });

  test('旧版 JSON（无 lessonSteps）仍可读', () {
    final p = ChapterProgress.tryParse(
      '{"version":1,"slices":["p1"],"bosses":[1]}',
    )!;
    expect(p.bosses, {1});
    expect(p.lessonStepCount(1, 1), 1);
  });

  test('课步骤记录可往返，且不被 withSlice/withBoss 丢失', () {
    final p = const ChapterProgress()
        .withLessonStep(2, 1, 'ch02-sound-concept')
        .withSlice(SliceLevel.p1)
        .withBoss(2);
    final back = ChapterProgress.tryParse(p.toJson())!;
    expect(back.lessonStepCount(2, 1), 1);
    expect(back.lessonStepCount(1, 1), 1);
    expect(back.bosses, {2});
  });
}
