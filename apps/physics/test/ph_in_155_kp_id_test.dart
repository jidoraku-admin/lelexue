// PH-IN-155：物理所有掌握事件的知识点 id 必须被服务端接受；课状态走共享判定。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/growth/growth.dart';
import 'package:shared/progress/lesson_lamps.dart';

void main() {
  test('physicsKnowledgePointId 对各类来源键都合格且稳定', () {
    for (final unit in ['ch01', 'ch03', 'ch06']) {
      for (final key in ['p1', 'p2', 'p4', 'boss', 'ch01-l1-g2', 'speed_track']) {
        final id = physicsKnowledgePointId(unit, key);
        expect(isServerAcceptableKnowledgePointId(id), isTrue, reason: id);
        expect(physicsKnowledgePointId(unit, key), id);
      }
    }
    expect(physicsKnowledgePointId('ch03', 'p2'), 'physics.g8.v1.u03.k002');
    expect(physicsKnowledgePointId('ch03', 'boss'), 'physics.g8.v1.u03.k900');
  });

  test('旧格式 id 被自检拦下', () {
    expect(
      physicsGrantSendable(const MasteryGrant('physics.ch01.p2', 2)),
      isFalse,
    );
    expect(
      physicsGrantSendable(const MasteryGrant('physics.ch01.boss', 2)),
      isFalse,
    );
  });

  test('课学∧练即完成，闯灯不参与（整章 Boss 不是本课事实）', () {
    final s = judgeLessonLamps(
      const LessonLampFacts(
        learned: true,
        practiced: true,
        dared: false,
        hasDare: false,
      ),
    );
    expect(s.status, LessonLampStatus.done);
    expect(countDoneLessons([s, s]), 2);
  });
}
