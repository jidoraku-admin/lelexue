import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/build_loader.dart';

/// C-IN-81 ①：全部搭建题的槽位换算成像素后互不重叠、都在装配板内。
void main() {
  for (final path in [
    'chemistry_unit2_build.json',
    'chemistry_unit4_5_build.json',
    'chemistry_unit4_build.json',
  ]) {
    test('槽位不重叠 $path', () {
      final qs = parseBuildQuestions(
        File('assets/rj/g9a/data/$path').readAsStringSync(),
      );
      expect(qs, isNotEmpty);
      for (final q in qs) {
        final r = [
          for (final s in q.slots) [s.x!, s.y!, s.x! + s.w!, s.y! + s.h!],
        ];
        for (var i = 0; i < r.length; i++) {
          expect(
            r[i][2] <= kBuildBoardW + 1 && r[i][3] <= kBuildBoardH + 1,
            isTrue,
            reason: '${q.id} 槽 $i 超出装配板',
          );
          for (var j = i + 1; j < r.length; j++) {
            final overlap =
                r[i][0] < r[j][2] &&
                r[j][0] < r[i][2] &&
                r[i][1] < r[j][3] &&
                r[j][1] < r[i][3];
            expect(overlap, isFalse, reason: '${q.id} 槽 $i 与 $j 重叠');
          }
        }
      }
    });
  }

  test('slotPx 比例换算、像素原样', () {
    expect(slotPx(0.5, 340), 170);
    expect(slotPx(120, 340), 120);
  });
}
