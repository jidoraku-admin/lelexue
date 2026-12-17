import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/domain/lesson_progress.dart';

// CH-66-e：课站点「学、练、闯」三盏灯口径。
void main() {
  test('无进度：三盏灯全灭', () {
    final l = lessonLightsOf(<String>{}, 1);
    expect([l.learn, l.practice, l.challenge], [false, false, false]);
    expect(l.lit, 0);
  });

  test('只学过：学亮，练、闯不亮', () {
    final l = lessonLightsOf({lessonStepKey(1, chineseLearnStep)}, 1);
    expect([l.learn, l.practice, l.challenge], [true, false, false]);
  });

  test('练过一步：学（老用户视为已学）与练亮，闯不亮', () {
    final l = lessonLightsOf({lessonStepKey(1, 'match')}, 1);
    expect([l.learn, l.practice, l.challenge], [true, true, false]);
  });

  test('六步全完成：三盏全亮；别的课不受影响', () {
    final done = {for (final s in chineseLessonSteps) lessonStepKey(1, s)};
    expect(lessonLightsOf(done, 1).lit, 3);
    expect(lessonLightsOf(done, 2).lit, 0);
  });
}
