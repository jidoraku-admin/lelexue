import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';

// PH-IN-157：每课「学」首屏（现象屏）配册内已有插图；插图文件必须存在。
void main() {
  for (var n = 1; n <= 6; n++) {
    test('ch0$n 每课首屏有配图且文件存在', () {
      final ls = parseLearnChapter(
        File('assets/pep/g8a/learn/ch0$n.json').readAsStringSync(),
      );
      for (final l in ls) {
        final s = l.screens.first;
        expect(s.figure, isNotNull, reason: '${l.lessonId}#1');
        expect(
          File('assets/pep/g8a/${s.figure}').existsSync(),
          isTrue,
          reason: '${l.lessonId}#1 ${s.figure}',
        );
      }
    });
  }
}
