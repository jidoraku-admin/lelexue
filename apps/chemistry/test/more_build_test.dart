import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/build_loader.dart';
import 'package:shared/game_kit/engines.dart';

void main() {
  test('B4-4、B6-1 数据通过校验，按答案可完成', () {
    final qs = parseBuildQuestions(
      File(moreBuildAssetPath).readAsStringSync(),
    );
    expect(qs.length, 2);
    for (final q in qs) {
      expect(q.safety, isNotEmpty);
      final e = DragBuildEngine()..start(q.toConfig(onAnswer: (_) {}));
      q.solution.forEach(e.place);
      expect(e.submit().completed, isTrue);
    }
  });
}
