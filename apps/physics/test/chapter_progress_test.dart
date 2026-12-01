import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/chapter_progress.dart';

void main() {
  test('闯关顺序：P1 始终可进入，其余需上一关通关', () {
    const none = ChapterOneProgress();
    expect(none.isUnlocked('p1'), isTrue);
    expect(none.isUnlocked('p2'), isFalse);
    expect(none.isUnlocked('p3'), isFalse);
    expect(none.isUnlocked('p4'), isFalse);

    final afterP1 = none.withPassed('p1');
    expect(afterP1.isUnlocked('p2'), isTrue);
    expect(afterP1.isUnlocked('p3'), isFalse);
  });

  test('未知关卡编号不可进入', () {
    expect(const ChapterOneProgress().isUnlocked('p9'), isFalse);
  });

  test('四关全部通关才获得徽章，且只看全部通关', () {
    var progress = const ChapterOneProgress();
    for (final id in ['p1', 'p2', 'p3']) {
      progress = progress.withPassed(id);
      expect(progress.allPassed, isFalse);
    }
    progress = progress.withPassed('p4');
    expect(progress.allPassed, isTrue);
    expect(chapterOneBadgeName, '机械运动观测区');
  });

  test('withPassed 不修改原对象', () {
    const original = ChapterOneProgress();
    original.withPassed('p1');
    expect(original.isPassed('p1'), isFalse);
  });
}
