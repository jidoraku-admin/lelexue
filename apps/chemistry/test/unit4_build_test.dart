import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/build_loader.dart';
import 'package:shared/game_kit/engines.dart';

void main() {
  final qs = parseBuildQuestions(
    File('assets/data/chemistry_unit4_build.json').readAsStringSync(),
  );

  test('X4-1、X4-4 数据通过校验且均含安全提示', () {
    expect(qs.length, 2);
    for (final q in qs) {
      expect(q.safety, isNotEmpty);
      expect(q.criticalTip, isNotEmpty);
      DragBuildEngine().start(q.toConfig(onAnswer: (_) {}));
    }
    expect(qs[1].safety, contains('不能直接饮用'));
  });

  test('X4-4 净水器：吸附层放错上报 wrongCritical，改正后完成', () {
    final e = DragBuildEngine()..start(qs[1].toConfig(onAnswer: (_) {}));
    e.place('sl1', 'p1');
    e.place('sl2', 'p2');
    e.place('sl3', 'p6');
    e.place('sl4', 'p4');
    expect(e.submit().wrongCritical, ['sl3']);
    e.clear();
    for (final s in qs[1].solution.entries) {
      e.place(s.key, s.value);
    }
    expect(e.submit().completed, isTrue);
  });
}
