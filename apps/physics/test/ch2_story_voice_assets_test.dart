// 第二章配音随应用打包核对：pubspec 登记目录，且回声山谷每个镜头（及各段结尾）都有非空配音文件。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/echo_story_fixture.dart';

void main() {
  test('pubspec 登记第二章配音目录', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('- assets/voice/ch2/'),
    );
  });

  test('回声山谷每个镜头都有非空配音文件', () {
    var n = 0;
    for (final seg in echoStory) {
      for (final shot in seg.shots) {
        final f = File('assets/voice/ch2/${shot.state.toLowerCase()}.mp3');
        expect(f.existsSync(), isTrue, reason: shot.state);
        expect(f.lengthSync(), greaterThan(0), reason: shot.state);
        n++;
      }
    }
    expect(n, greaterThanOrEqualTo(16));
  });
}
