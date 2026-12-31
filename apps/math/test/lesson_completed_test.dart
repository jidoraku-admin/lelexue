// 「完成」口径（五科统一）：学完且练到 1★；闯不计。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_progress.dart';

const _lesson = LessonSpec(
  unitNo: 2,
  lessonNo: 1,
  name: '课',
  kps: ['k001', 'k002'],
  kpPrefix: 'math.g3.v1',
);
final _kps = _lesson.kpIds;

void main() {
  test('只学没练：不算完成', () {
    expect(
      lessonCompleted(_lesson, learned: true, awarded: {}, kpsWithItems: _kps),
      isFalse,
    );
  });

  test('练到 1★但没学完：不算完成', () {
    expect(
      lessonCompleted(
        _lesson,
        learned: false,
        awarded: {for (final k in _kps) '$k|1'},
        kpsWithItems: _kps,
      ),
      isFalse,
    );
  });

  test('只有部分知识点到 1★：不算完成', () {
    expect(
      lessonCompleted(
        _lesson,
        learned: true,
        awarded: {'${_kps.first}|1'},
        kpsWithItems: _kps,
      ),
      isFalse,
    );
  });

  test('学完且每个有题知识点都到 1★：完成（不需要 2★/闯）', () {
    expect(
      lessonCompleted(
        _lesson,
        learned: true,
        awarded: {for (final k in _kps) '$k|1'},
        kpsWithItems: _kps,
      ),
      isTrue,
    );
  });

  test('本课没有可练的题：学完即完成', () {
    expect(
      lessonCompleted(_lesson, learned: true, awarded: {}, kpsWithItems: {}),
      isTrue,
    );
  });
}
