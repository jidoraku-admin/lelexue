import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// EN-T-459 resolution-english 附带发现 2：教材 p4–5 没有 What's your name?，
// U1 点词成句与跟读打分不再用这一句，换成教材人物自我介绍（已有音频）。
void main() {
  String read(String p) => File(p).readAsStringSync();

  test("sentence_tap / read_along_score 的 U1 不含 What's your name?", () {
    for (final f in ['sentence_tap', 'read_along_score']) {
      final s = read('assets/data/pep/$f.json');
      expect(s.contains("What's your name?"), isFalse, reason: f);
      expect(s.contains("Hi, I'm Sarah."), isTrue, reason: f);
    }
  });

  test('替换句有音频', () {
    final a = read('assets/audio/audio_index.json');
    expect(a.contains('"Hi, I\'m Sarah."'), isTrue);
  });
}
