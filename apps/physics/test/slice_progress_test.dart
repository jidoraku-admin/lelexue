import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/slice_progress.dart';

void main() {
  group('闯关顺序', () {
    test('只有 P1 初始可进入，其余关锁定', () {
      const p = SliceProgress();
      expect(p.isUnlocked(SliceLevel.p1), isTrue);
      expect(p.isUnlocked(SliceLevel.p2), isFalse);
      expect(p.isUnlocked(SliceLevel.p4), isFalse);
    });
    test('通过上一关后解锁下一关，不能跳关', () {
      final p = const SliceProgress().markPassed(SliceLevel.p1);
      expect(p.isUnlocked(SliceLevel.p2), isTrue);
      expect(p.isUnlocked(SliceLevel.p3), isFalse);
    });
    test('四关全部通过后获得徽章', () {
      var p = const SliceProgress();
      for (final l in SliceLevel.values) {
        expect(p.badgeEarned, isFalse);
        p = p.markPassed(l);
      }
      expect(p.badgeEarned, isTrue);
    });
  });

  group('通关规则', () {
    test('不少于 5 题且正确率 ≥80% 才通关', () {
      expect(passesSliceLevel(correct: 4, total: 5), isTrue);
      expect(passesSliceLevel(correct: 3, total: 5), isFalse);
      expect(passesSliceLevel(correct: 4, total: 4), isFalse);
      expect(passesSliceLevel(correct: 0, total: 0), isFalse);
    });
  });
}
