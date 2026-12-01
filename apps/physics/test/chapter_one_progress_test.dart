import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/progress/chapter_one_progress.dart';

void main() {
  test('只有 P1 初始可进入，其余关卡依次解锁', () {
    const p = ChapterOneProgress();
    expect(p.isUnlocked('P1'), isTrue);
    expect(p.isUnlocked('P2'), isFalse);
    expect(p.isUnlocked('P4'), isFalse);

    final afterP1 = p.markPassed('P1');
    expect(afterP1.isUnlocked('P2'), isTrue);
    expect(afterP1.isUnlocked('P3'), isFalse);
  });

  test('跳过前一关不能解锁后一关', () {
    final p = const ChapterOneProgress().markPassed('P3');
    expect(p.isUnlocked('P4'), isFalse);
    expect(p.isPassed('P3'), isTrue);
  });

  test('四关全部通关后获得徽章', () {
    var p = const ChapterOneProgress();
    for (final s in chapterOneSliceOrder) {
      expect(p.badgeEarned, isFalse);
      p = p.markPassed(s);
    }
    expect(p.badgeEarned, isTrue);
    expect(chapterOneBadgeName, '机械运动观测区');
  });

  test('非法关卡编号抛出 ArgumentError', () {
    expect(
      () => const ChapterOneProgress().isUnlocked('P9'),
      throwsArgumentError,
    );
    expect(
      () => const ChapterOneProgress().markPassed('P0'),
      throwsArgumentError,
    );
  });
}
