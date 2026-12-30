import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 界面文字里不用彩色表情（🔊❤ 等）：网页版没有内置字体时会去外网下载 Noto Color Emoji，
/// 外部请求必须为 0（决定：页面不依赖外网字体）。
void main() {
  test('lib 里的界面文字没有彩色表情符号', () {
    final emoji = RegExp('[\u{1F000}-\u{1FFFF}\u2764\u26A1\u2705\u274C]', unicode: true);
    final bad = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      var n = 0;
      for (final line in f.readAsLinesSync()) {
        n++;
        if (line.trimLeft().startsWith('//')) continue;
        if (emoji.hasMatch(line)) bad.add('${f.path}:$n');
      }
    }
    expect(bad, isEmpty);
  });
}
