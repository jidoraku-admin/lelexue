import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/uniform_motion.dart';

import 'support/ch01_fixture.dart';

// PH-110-e：P2–P4 与 Boss 只由题库文件提供，Dart 常量已删除；
// 这里核对文件内容与转换后的题目对象一致，且判题可用。
void main() {
  test('P2：id、数值与判题', () {
    final bank = loadBank('ch01-p2-speed.json');
    expect(bank.items.length, 5);
    expect(ch01.p2.length, bank.items.length);
    for (var i = 0; i < bank.items.length; i++) {
      final it = bank.items[i];
      final q = ch01.p2[i];
      expect(it.id, 'physics.g8.v1.u01.i${201 + i}');
      expect(it.stem, q.prompt);
      expect((it.params['distanceM'] as num).toDouble(), q.distanceM);
      expect((it.params['timeS'] as num).toDouble(), q.timeS);
      expect(it.judgeText('${q.trueSpeedMps} m/s'), isTrue);
      expect(it.judgeText('${q.trueSpeedMps * 3} m/s'), isFalse);
      expect(it.explanation, isNotEmpty);
    }
  });

  test('P3：数据、选项与答案', () {
    final bank = loadBank('ch01-p3-uniform.json');
    expect(bank.items.length, 5);
    expect(ch01.p3.length, bank.items.length);
    for (var i = 0; i < bank.items.length; i++) {
      final it = bank.items[i];
      final q = ch01.p3[i];
      expect(it.id, 'physics.g8.v1.u01.i${301 + i}');
      expect(it.stem, q.prompt);
      expect((it.params['intervalS'] as num).toDouble(), q.intervalS);
      expect(
        (it.params['cumulativeM'] as List).map((e) => (e as num).toDouble()),
        q.cumulativeM,
      );
      // 选项按题 id 洗牌（PH-IN-62）：按文字核对正确选项。
      expect(it.options.toSet(), {'匀速', '变速'});
      expect(
        it.options[it.correctIndex!],
        q.answer == MotionKind.uniform ? '匀速' : '变速',
      );
      expect(it.explanation, isNotEmpty);
    }
  });

  test('P4：题干、选项与答案', () {
    final bank = loadBank('ch01-p4-frame.json');
    expect(bank.items.length, 5);
    expect(ch01.p4.length, bank.items.length);
    for (var i = 0; i < bank.items.length; i++) {
      final it = bank.items[i];
      final q = ch01.p4[i];
      expect(it.id, 'physics.g8.v1.u01.i${401 + i}');
      expect(it.stem, q.prompt);
      expect(it.options, q.options);
      expect(it.correctIndex, q.correctIndex);
      expect(it.explanation, isNotEmpty);
    }
  });

  test('Boss：8 道正式题与 4 道备用题，每个知识点 2 + 1', () {
    final bank = loadBank('ch01-boss.json');
    expect(bank.items.length, 12);
    expect(ch01.boss.length, 8);
    expect(ch01.bossReserve.keys.toSet(), BossPoint.values.toSet());
    for (final p in BossPoint.values) {
      expect(ch01.boss.where((q) => q.point == p).length, 2);
      expect(ch01.bossReserve[p]!.point, p);
    }
    final formal = bank.items.where((it) => it.params['role'] != 'reserve');
    final reserve = bank.items.where((it) => it.params['role'] == 'reserve');
    expect(formal.length, 8);
    expect(reserve.length, 4);
    for (var i = 0; i < ch01.boss.length; i++) {
      final it = formal.elementAt(i);
      expect(it.id, 'physics.g8.v1.u01.i${501 + i}');
      expect(ch01.boss[i].prompt, it.stem);
      expect(ch01.boss[i].options, it.options);
      expect(ch01.boss[i].correctIndex, it.correctIndex);
      expect(ch01.boss[i].explanation, it.explanation);
    }
  });
}
