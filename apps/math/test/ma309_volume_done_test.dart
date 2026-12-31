// MA-300：整册学完判定——全部课的学、练、闯灯都亮才算（首页据此显示「本册学完啦」）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_pages.dart';

void main() {
  final lessons = mathLessonManifest;

  Set<String> allDone() => {
    for (final l in lessons) ...[
      learnLessonId(l),
      practiceDoneId(l),
      dareDoneId(l),
    ],
  };

  test('全册 40 课', () => expect(lessons.length, 40));

  test('全部灯亮：整册学完', () {
    expect(isVolumeDone(starsOf: (_) => 0, done: allDone()), isTrue);
  });

  test('只靠星级 2★ 也算练、闯亮，但还要学完', () {
    final learnedOnly = {for (final l in lessons) learnLessonId(l)};
    expect(isVolumeDone(starsOf: (_) => 2, done: learnedOnly), isTrue);
    expect(isVolumeDone(starsOf: (_) => 2, done: <String>{}), isFalse);
  });

  test('缺任何一课的任何一盏灯都不算', () {
    for (final pick in [0, lessons.length ~/ 2, lessons.length - 1]) {
      for (final kind in ['learn', 'practice', 'dare']) {
        final l = lessons[pick];
        final done = allDone()
          ..remove(switch (kind) {
            'learn' => learnLessonId(l),
            'practice' => practiceDoneId(l),
            _ => dareDoneId(l),
          });
        expect(
          isVolumeDone(starsOf: (_) => 0, done: done),
          isFalse,
          reason: '第 ${l.unitNo} 单元第 ${l.lessonNo} 课缺「$kind」灯',
        );
      }
    }
  });

  test('没有课时不算学完', () {
    expect(isVolumeDone(lessons: const [], starsOf: (_) => 2, done: {}), isFalse);
  });
}
