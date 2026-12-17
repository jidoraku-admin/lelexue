import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/build_loader.dart';
import 'package:shared/game_kit/engines.dart';

void main() {
  final qs = parseBuildQuestions(
    File('assets/rj/g9a/data/chemistry_unit4_build.json').readAsStringSync(),
  );

  test('X4-1 数据通过校验且含安全提示（X4-4 在 unit4_5 数据中，不重复）', () {
    expect(qs.length, 1);
    expect(qs[0].safety, isNotEmpty);
    expect(qs[0].criticalTip, isNotEmpty);
    DragBuildEngine().start(qs[0].toConfig(onAnswer: (_) {}));
  });

  test('X4-1 过滤：滤纸放错上报 wrongCritical，改正后完成', () {
    final e = DragBuildEngine()..start(qs[0].toConfig(onAnswer: (_) {}));
    e.place('sl1', 'p2');
    e.place('sl2', 'p3');
    e.place('sl3', 'p5');
    expect(e.submit().wrongCritical, ['sl1']);
    e.clear();
    for (final s in qs[0].solution.entries) {
      e.place(s.key, s.value);
    }
    expect(e.submit().completed, isTrue);
  });
}
