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
  test('第 3 关光路几何：镜 1 转到 45° 反射向上正好射到镜 2，目标在末向上', () {
    final l = aimLevels[2];
    expect(traceRay(l, [45, 135]).length, 2);
    expect(hitsTarget(l, [45, 135]), isTrue);
    // 镜 1 初始 135° 反射向下，射不到镜 2。
    expect(traceRay(l, [135, 135]).length, 1);
    expect(hitsTarget(l, [135, 135]), isFalse);
    // 镜 1 对了、镜 2 不对：到了镜 2 但方向不对。
    expect(hitsTarget(l, [45, 45]), isFalse);
    for (final x in aimLevels) {
      expect(solve(x), isNotNull);
    }
  });
}
