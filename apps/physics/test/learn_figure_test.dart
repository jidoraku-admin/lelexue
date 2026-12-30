import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';

// PH-IN-157：「学」每屏都有画面（插图、演示或拖动演示）；插图文件必须存在。
void main() {
  for (var n = 1; n <= 6; n++) {
    test('ch0$n 每屏有画面且插图文件存在', () {
      final ls = parseLearnChapter(
        File('assets/pep/g8a/learn/ch0$n.json').readAsStringSync(),
      );
      for (final l in ls) {
        for (final s in l.screens) {
          expect(s.hasVisual, isTrue, reason: l.lessonId);
          if (s.figure != null && !s.figure!.startsWith('code:')) {
            expect(
              File('assets/pep/g8a/${s.figure}').existsSync(),
              isTrue,
              reason: '${l.lessonId} ${s.figure}',
            );
          }
        }
      }
    });
  }
}
