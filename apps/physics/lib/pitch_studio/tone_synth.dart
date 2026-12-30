// 调音台用的本地合成音（PH-IN-108）：不用外部音频，纯 Dart 生成 16 位单声道 WAV。
// 音量设上限 [kMaxPeak]（满振幅也只到 0.5），开头结尾各 40 毫秒淡入淡出，防止突响和爆音。
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:shared/audio/audio_failure.dart';

import '../audio/audio_guard.dart';

const int kSampleRate = 22050;
const double kMaxPeak = 0.5;

/// 音色：各次谐波的相对强度（第 1 项是基频）。
enum Timbre {
  /// 只有基频，圆润（笛子一类）。
  flute([1.0]),

  /// 奇次谐波，空洞（单簧管一类）。
  clarinet([1.0, 0, 1 / 3, 0, 1 / 5, 0, 1 / 7]),

  /// 各次谐波都有，明亮（弦乐一类）。
  violin([1.0, 1 / 2, 1 / 3, 1 / 4, 1 / 5, 1 / 6, 1 / 7, 1 / 8]);

  const Timbre(this.harmonics);
  final List<double> harmonics;
}

/// 某一时刻的波形值（-1～1，已按谐波归一）；画波形和合成声音用同一个公式。
double waveAt(double t, double freq, Timbre timbre) {
  var sum = 0.0, norm = 0.0;
  for (var k = 0; k < timbre.harmonics.length; k++) {
    final a = timbre.harmonics[k];
    if (a == 0) continue;
    sum += a * math.sin(2 * math.pi * freq * (k + 1) * t);
    norm += a;
  }
  return norm == 0 ? 0 : sum / norm;
}

/// 合成 [seconds] 秒的音。[amp] 为 0～1 的振幅，最终峰值不超过 [kMaxPeak]。
Uint8List synthWav({
  required double freq,
  required double amp,
  Timbre timbre = Timbre.flute,
  double seconds = 0.7,
}) {
  final n = (kSampleRate * seconds).round();
  final fade = (kSampleRate * 0.04).round();
  final data = ByteData(44 + n * 2);
  void ascii(int off, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(off + i, s.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  data.setUint32(4, 36 + n * 2, Endian.little);
  ascii(8, 'WAVEfmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, kSampleRate, Endian.little);
  data.setUint32(28, kSampleRate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  data.setUint32(40, n * 2, Endian.little);
  final gain = amp.clamp(0.0, 1.0) * kMaxPeak;
  for (var i = 0; i < n; i++) {
    final env = math.min(1.0, math.min(i, n - 1 - i) / fade);
    final v = waveAt(i / kSampleRate, freq, timbre) * gain * env;
    data.setInt16(44 + i * 2, (v * 32767).round(), Endian.little);
  }
  return data.buffer.asUint8List();
}

/// 播放出口：默认用 audioplayers，失败一律静默（无声设备、浏览器未授权都不影响通关）。
abstract class ToneSink {
  Future<void> play(Uint8List wav);
  void dispose() {}
}

class AudioToneSink implements ToneSink {
  AudioPlayer? _p;

  @override
  Future<void> play(Uint8List wav) async {
    try {
      _p ??= AudioPlayer();
      final p = _p!;
      await p.stop();
      await guardedPlay(
        what: '音高工作室合成音',
        start: () => p.play(BytesSource(wav, mimeType: 'audio/wav')),
        states: p.onPlayerStateChanged,
      );
    } catch (e) {
      AudioFailureReporter.report('音高工作室合成音', e);
    }
  }

  @override
  void dispose() => _p?.dispose();
}
