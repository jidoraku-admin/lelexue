import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// 画布上自己画的文字（刻度数字、示意图标注）必须指定随包字体。
// 不指定时用默认字体，在连不上 Google 字体的网络里一个字都画不出来：温度计、刻度尺只剩刻线没有数字。
void main() {
  test('lib 里每个 TextPainter 的 TextStyle 都指定 LxTheme.fontFamily', () {
    final bad = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final s = f.readAsStringSync();
      for (final m in RegExp(r'TextPainter\(').allMatches(s)) {
        final j = s.indexOf('TextStyle(', m.start);
        if (j == -1 || j - m.start > 500 ||
            !s.substring(j, j + 80).contains('fontFamily: LxTheme.fontFamily')) {
          final line = '\n'.allMatches(s.substring(0, m.start)).length + 1;
          bad.add('${f.path}:$line');
        }
      }
    }
    expect(bad, isEmpty, reason: '这些 TextPainter 没指定随包字体：$bad');
  });
}
