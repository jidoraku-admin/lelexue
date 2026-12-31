// 「学」页朗读喇叭：先播打包的配音（按原文指纹），没有再交给本机朗读；文字不上传、不保存。
// 实际朗读与「4 秒没出声就提示」由共通 NarrationSpeaker 负责（数学、物理、化学共用）。
import 'dart:async';

import 'package:shared/narration/narration_speaker.dart';
import 'package:shared/narration/packaged_clips.dart';

import '../core/physics_assets.dart';
import 'learn_narration_backend.dart';

abstract class LearnSpeaker {
  bool get supported;
  void speak(String text);
  void stop();
}

class _SharedLearnSpeaker implements LearnSpeaker {
  _SharedLearnSpeaker() {
    // 先把配音清单读进来，喇叭才知道「设备不能朗读，但有配音」也算能读。
    unawaited(_clips.preload());
  }

  // 有打包配音（按原文指纹找 assets/narration/physics/）就先播，没有再退回设备朗读。
  final PackagedNarrationClips _clips = PackagedNarrationClips(
    bundle: PhysicsAssetBundle(),
    subject: 'physics',
    backend: AudioplayersNarrationBackend(),
  );
  late final NarrationSpeaker _s = NarrationSpeaker(clips: _clips);

  @override
  bool get supported => _s.deviceSupported || _clips.hasClips;
  @override
  void speak(String text) => _s.speak(text);
  @override
  void stop() => _s.stop();
}

LearnSpeaker createDeviceSpeaker() => _SharedLearnSpeaker();
