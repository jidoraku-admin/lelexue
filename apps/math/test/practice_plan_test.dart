// R8：练习安排纯函数。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/practice_plan.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';

LessonSpec _l(int no, {String? game, List<String> ids = const [], int g = 5}) =>
    LessonSpec(
      unitNo: 1,
      lessonNo: no,
      name: 'l$no',
      kps: const ['k001'],
      kpPrefix: 'math.g3.v1',
      mainGame: game,
      checkItemIds: ids,
      groupSize: g,
    );

void main() {
  final m = [
    _l(1, game: 'ruler', ids: [for (var i = 0; i < 12; i++) 'q$i']),
    _l(2),
    _l(3, game: 'x', g: 9, ids: ['a', 'b', 'c', 'd', 'e', 'f', 'g']),
  ];

  test('有 mainGame 的课先出操作玩法，小检查每组 ≤5 题', () {
    final p = planFor('1-1', m);
    expect(p.hasMainGame, isTrue);
    expect(p.mainGame, 'ruler');
    expect(p.checkGroup(0).length, 5);
    expect(p.checkGroup(2), ['q10', 'q11']);
    expect(p.checkGroup(3), isEmpty);
  });

  test('groupSize 超过 5 被压回 5', () {
    expect(planFor('1-3', m).checkGroup(0).length, 5);
  });

  test('无 mainGame 的课与现状一致（回归）', () {
    final p = planFor('1-2', m);
    expect(p.hasMainGame, isFalse);
    expect(p.checkItemIds, isEmpty);
  });

  test('课表外的课按无操作玩法处理', () {
    expect(planFor('9-9', m).hasMainGame, isFalse);
  });

  test('小检查答错不扣分', () {
    expect(planFor('1-1', m).checkPenalizes, isFalse);
  });
}
