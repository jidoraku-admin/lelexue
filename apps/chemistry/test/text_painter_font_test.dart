import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-125：画布文字（TextPainter）必须指定随包字体，
/// 否则大陆连不上 Google 字体时画布文字不显示（见 PR #6954）。
void main() {
  test('lib 内每个 TextPainter 的 TextStyle 都指定 LxTheme.fontFamily', () {
    final bad = <String>[];
    var painters = 0;
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (!lines[i].contains('TextPainter(')) continue;
        painters++;
        final block = lines.skip(i).take(14).join('\n');
        if (!block.contains('fontFamily: LxTheme.fontFamily')) {
          bad.add('${f.path}:${i + 1}');
        }
      }
    }
    expect(painters, greaterThanOrEqualTo(9));
    expect(bad, isEmpty, reason: '未指定随包字体：$bad');
  });
}
