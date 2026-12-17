// PH-101-b：首关音效触发表与文件完整性。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/audio/sfx_cues.dart';

import 'support/ch01_fixture.dart';

void main() {
  test('首次读对 → firstCorrect；之后读对 → correct；读错 → wrong', () {
    expect(
      sfxCueForReading(correct: true, correctCount: 1),
      SfxCue.firstCorrect,
    );
    expect(sfxCueForReading(correct: true, correctCount: 2), SfxCue.correct);
    expect(sfxCueForReading(correct: false, correctCount: 0), SfxCue.wrong);
  });

  test('每个音效都有文件，且是 1 秒内的 WAV', () {
    for (final cue in SfxCue.values) {
      final f = File(kSfxAssets[cue]!);
      expect(f.existsSync(), isTrue, reason: '$cue 缺文件');
      final b = f.readAsBytesSync();
      expect(String.fromCharCodes(b.sublist(0, 4)), 'RIFF');
      expect(b.length < 22050 * 2 + 44, isTrue, reason: '$cue 超过 1 秒');
    }
  });

  test('灯灯首次鼓励文案', () {
    expect(ch01.p1Texts['lampFirstCorrect'], contains('第一次读对'));
  });

  test('SilentSfxPlayer 不抛异常', () {
    for (final c in SfxCue.values) {
      const SilentSfxPlayer().play(c);
    }
  });
}
