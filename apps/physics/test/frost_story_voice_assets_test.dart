// PH-306 配音音频随应用打包核对（Refs #5 #2859）：20 个镜头都有音频文件，且 pubspec 已登记目录。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'support/frost_story_fixture.dart';
import 'package:lelexue_physics/story/story_data.dart' show frostVoiceAsset;

void main() {
  test('pubspec 登记第三章配音目录', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('- assets/voice/ch3/'));
  });

  test('每个镜头都有非空配音文件', () {
    var n = 0;
    for (final seg in frostStory) {
      for (final shot in seg.shots) {
        final f = File(frostVoiceAsset(shot.state));
        expect(f.existsSync(), isTrue, reason: shot.state);
        expect(f.lengthSync(), greaterThan(0), reason: shot.state);
        n++;
      }
    }
    expect(n, 20);
  });
}
