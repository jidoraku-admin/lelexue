import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:shared/feedback/feedback.dart';

/// 用 audioplayers 播放合成的 WAV 对错音效（S-73-b）。失败由 FeedbackSound 静默处理。
class AudioplayersFeedbackBackend implements FeedbackSoundBackend {
  final AudioPlayer _player = AudioPlayer();

  @override
  Future<void> playWav(Uint8List wav) async {
    await _player.stop();
    await _player.play(BytesSource(wav, mimeType: 'audio/wav'));
  }
}
