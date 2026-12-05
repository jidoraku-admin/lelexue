import 'package:flutter_test/flutter_test.dart';
import 'package:shared/animation/animation.dart';

void main() {
  group('AnimationKey', () {
    test('合法键', () {
      expect(AnimationKey('chemistry.c0.lamp_idle').value,
          'chemistry.c0.lamp_idle');
      expect(AnimationKey('a'), AnimationKey('a'));
    });
    test('非法键', () {
      for (final bad in ['', 'A.b', 'a..b', '.a', 'a.', 'a b', 'a/b.json']) {
        expect(() => AnimationKey(bad), throwsArgumentError, reason: bad);
      }
    });
  });

  test('事件携带信息', () {
    final e = AnimationEvent(AnimationEventType.stateChanged, AnimationKey('x'),
        state: 'cheer');
    expect(e.state, 'cheer');
    expect(e.error, isNull);
  });
}
