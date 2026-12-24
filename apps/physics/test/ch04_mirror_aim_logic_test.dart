import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch04_mirror_aim_logic.dart';

void main() {
  test('反射定律：反射角恒等于入射角，且由镜面角真实算出', () {
    for (var dir = 0; dir < 360; dir += 15) {
      for (var s = 0; s < 180; s += 15) {
        final st = reflectOnce(dir, s);
        if (st == null) continue;
        expect(st.reflectedAngle, st.incidentAngle);
        expect(st.incidentAngle, inInclusiveRange(0, 90));
      }
    }
    final r = reflectOnce(0, 90)!;
    expect(r.incidentAngle, 0);
    expect(r.outgoingDir, 180);
    final r45 = reflectOnce(0, 45)!;
    expect(r45.incidentAngle, 45);
    expect(r45.outgoingDir, 90);
    expect(r45.normalDir, 135);
  });

  test('光平行于镜面时擦过，不反射', () {
    expect(reflectOnce(0, 0), isNull);
    expect(reflectOnce(180, 0), isNull);
  });

  test('点镜子循环转到下一档', () {
    const m = MirrorSpec(90, [90, 45, 135]);
    expect(nextOption(m, 90), 45);
    expect(nextOption(m, 135), 90);
  });

  test('每关可解，初始摆放不直接过关，且有新规则文案', () {
    for (final l in aimLevels) {
      expect(isSolvable(l), isTrue, reason: l.id);
      expect(
        hitsTarget(l, [for (final m in l.mirrors) m.initial]),
        isFalse,
        reason: '${l.id} 初始不应已过关',
      );
      expect(l.newRule, isNotEmpty);
    }
    expect(hitsTarget(aimLevels[0], [45]), isTrue);
    expect(hitsTarget(aimLevels[1], [30]), isTrue);
  });
}
