import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/lamp/sfx.dart';

void main() {
  test('触发表：首次正确=firstCorrect，之后正确=correct，错=wrong', () {
    expect(sfxForAnswer(correct: true, correctBefore: 0), SfxCue.firstCorrect);
    expect(sfxForAnswer(correct: true, correctBefore: 3), SfxCue.correct);
    expect(sfxForAnswer(correct: false, correctBefore: 0), SfxCue.wrong);
    expect(sfxForAnswer(correct: false, correctBefore: 2), SfxCue.wrong);
  });

  test('每个音效文件存在、是 WAV 且时长短于 1 秒', () {
    for (final c in SfxCue.values) {
      final f = File(c.asset);
      expect(f.existsSync(), isTrue, reason: c.asset);
      final b = f.readAsBytesSync();
      expect(String.fromCharCodes(b.sublist(0, 4)), 'RIFF');
      expect(b.length, lessThan(22050 * 2 * 1));
    }
  });
}
