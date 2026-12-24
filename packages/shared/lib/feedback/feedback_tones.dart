import 'dart:math' as math;
import 'dart:typed_data';

/// 对错反馈音（S-73-b）。音效由代码合成的纯正弦音，无第三方素材，无许可证问题；
/// 来源登记见 docs/architecture/shared/feedback-audio.md。
enum FeedbackTone { correct, wrong }

/// 生成 16 位单声道 PCM WAV。[volume] 取 0~1。
Uint8List synthesizeTone(FeedbackTone tone,
    {double volume = 1, int rate = 22050}) {
  final v = volume.clamp(0.0, 1.0);
  // 答对：上行两音（C5→G5，明亮）；答错：单个低音（A3，柔和，不刺耳）。
  final notes = tone == FeedbackTone.correct
      ? const [(523.25, 0.11), (783.99, 0.18)]
      : const [(220.0, 0.28)];
  final samples = <int>[];
  for (final (freq, secs) in notes) {
    final n = (rate * secs).round();
    for (var i = 0; i < n; i++) {
      final env = math.min(1.0, math.min(i / 200, (n - i) / 400)); // 淡入淡出防爆音
      final s = math.sin(2 * math.pi * freq * i / rate) * 0.5 * v * env;
      samples.add((s * 32767).round());
    }
  }
  final data = ByteData(44 + samples.length * 2);
  void str(int o, String s) {
    for (var i = 0; i < 4; i++) {
      data.setUint8(o + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + samples.length * 2, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, rate, Endian.little);
  data.setUint32(28, rate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  str(36, 'data');
  data.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    data.setInt16(44 + i * 2, samples[i], Endian.little);
  }
  return data.buffer.asUint8List();
}
