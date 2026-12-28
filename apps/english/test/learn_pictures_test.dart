import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/learn_pictures.dart';
import 'package:lelexue_english/domain/learn_script.dart';

void main() {
  test('EN-T-702：所有单元的「学」内容屏都有图，且图文件存在', () {
    var screens = 0;
    for (var u = 1; u <= 6; u++) {
      final scripts = parseLearnScripts(
        File('assets/learn/pep/unit$u.json').readAsStringSync(),
      );
      for (final script in scripts.values) {
        for (final s in script.screens) {
          if (s.type == LearnScreenType.check) continue;
          final pics = learnPictureAssets(s, script.lessonId);
          expect(pics, isNotEmpty, reason: '${script.lessonId} 有屏没图');
          expect(pics.length, lessThanOrEqualTo(learnPictureMax));
          for (final a in pics) {
            expect(File(a).existsSync(), isTrue, reason: '缺文件 $a');
          }
          screens++;
        }
      }
    }
    expect(screens, greaterThan(100));
  });

  test('场景屏没有词图时用本单元插图', () {
    const s = LearnScreen(type: LearnScreenType.scene, text: '一个故事开始了。');
    expect(learnPictureAssets(s, 'u3-a'), ['assets/art/pep/units/unit3.svg']);
    expect(learnUnitArt('x'), 'assets/art/pep/units/subject.svg');
  });
}
