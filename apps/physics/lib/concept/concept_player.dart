// 概念动画播放器（PH-101-e，Refs #5）：经 S-12-d 封装（AnimationService）调用，不直接引入引擎（0023 第 5 条）。
// 逐镜头播放 StorySegment；可随时跳过，跳过与播完都不影响学习进度（0043：单段 30–60 秒可跳过）。
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';
import 'package:shared/widgets/widgets.dart';

import '../audio/story_voice.dart';
import '../core/common_texts.dart';
import '../story/race_story.dart';

class ConceptPlayer extends StatefulWidget {
  const ConceptPlayer({
    super.key,
    required this.segment,
    required this.animationKey,
    required this.service,
    this.onFinished,
    this.voiceDir,
    this.voice,
  });

  final StorySegment segment;
  final AnimationKey animationKey;
  final AnimationService service;

  /// 播完或跳过后回调；参数 true 表示被跳过。
  final void Function(bool skipped)? onFinished;

  /// 配音目录名（如 ch2）；不为空时每个分镜进入就播放对应配音（PH-IN-183）。
  final String? voiceDir;

  /// 配音出口；为空且有 [voiceDir] 时用默认播放器（测试可注入假实现）。
  final StoryVoice? voice;

  @override
  State<ConceptPlayer> createState() => _ConceptPlayerState();
}

class _ConceptPlayerState extends State<ConceptPlayer> {
  AnimationHandle? _handle;
  Timer? _timer;
  int _index = 0;
  bool _done = false;
  StoryVoice? _voice;

  void _speak() {
    final dir = widget.voiceDir;
    if (dir == null) return;
    _voice?.play(storyVoiceAsset(dir, widget.segment.shots[_index].state));
  }

  @override
  void initState() {
    super.initState();
    if (widget.voiceDir != null) _voice = widget.voice ?? AudioStoryVoice();
    // 键未登记时仍按占位镜头表播放（widget 回退，0023 第 4 条）。
    if (widget.service.isAvailable(widget.animationKey)) {
      _handle = widget.service.create(widget.animationKey)..play();
    }
    _speak();
    _schedule();
  }

  void _schedule() {
    _timer = Timer(
      Duration(seconds: widget.segment.shots[_index].seconds),
      _advance,
    );
  }

  void _advance() {
    if (_index + 1 >= widget.segment.shots.length) {
      _finish(false);
    } else {
      setState(() => _index++);
      _speak();
      _schedule();
    }
  }

  void _finish(bool skipped) {
    if (_done) return;
    _timer?.cancel();
    _handle?.dispose();
    _handle = null;
    _voice?.stop();
    setState(() => _done = true);
    widget.onFinished?.call(skipped);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _handle?.dispose();
    _voice?.stop();
    if (widget.voice == null) _voice?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return const SizedBox.shrink();
    final shot = widget.segment.shots[_index];
    return LxCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 220, child: StoryShotView(shot: shot)),
          Align(
            alignment: Alignment.centerRight,
            child: FutureBuilder<String>(
              future: loadCommonText('conceptSkip'),
              initialData: CommonText.cached?['conceptSkip'] ?? '',
              builder: (context, s) => LxButton.secondary(
                key: const Key('concept-skip'),
                onPressed: () => _finish(true),
                label: s.data ?? '',
                expand: false,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// K1 长度测量在 P1 讲解段使用的资源键（登记见 [k1ServiceFor]）。
final k1AnimationKey = AnimationKey('physics.ch01.k1_ruler');

/// 默认服务：登记 K1 为一次性动画，无引擎时回退 widget。
AnimationService k1ServiceFor() {
  final s = DefaultAnimationService();
  s.register(k1AnimationKey, AnimationKind.oneShot);
  return s;
}

/// K4 速度在 P2 讲解段使用的资源键（PH-102-g）。
final k4AnimationKey = AnimationKey('physics.ch01.k4_speed');

/// 默认服务：登记 K4 为一次性动画，无引擎时回退 widget。
AnimationService k4ServiceFor() {
  final s = DefaultAnimationService();
  s.register(k4AnimationKey, AnimationKind.oneShot);
  return s;
}

/// K2 时间测量在 P2 讲解段使用的资源键（PH-102-d）。
final k2AnimationKey = AnimationKey('physics.ch01.k2_stopwatch');

/// K2 默认服务：登记为一次性动画，无引擎时回退 widget。
AnimationService k2ServiceFor() {
  final s = DefaultAnimationService();
  s.register(k2AnimationKey, AnimationKind.oneShot);
  return s;
}

/// K5 匀速与变速在 P3 讲解段使用的资源键（PH-103-d）。
final k5AnimationKey = AnimationKey('physics.ch01.k5_uniform');

/// K5 默认服务：登记为一次性动画，无引擎时回退 widget。
AnimationService k5ServiceFor() {
  final s = DefaultAnimationService();
  s.register(k5AnimationKey, AnimationKind.oneShot);
  return s;
}

/// K3 参照物在 P4 讲解段使用的资源键（PH-104-d）。
final k3AnimationKey = AnimationKey('physics.ch01.k3_reference');

/// K3 默认服务：登记为一次性动画，无引擎时回退 widget。
AnimationService k3ServiceFor() {
  final s = DefaultAnimationService();
  s.register(k3AnimationKey, AnimationKind.oneShot);
  return s;
}

/// K6 斜面测速在 P2 讲解段使用的资源键（PH-102-j）。
final k6AnimationKey = AnimationKey('physics.ch01.k6_incline');

/// K6 默认服务：登记为一次性动画，无引擎时回退 widget。
AnimationService k6ServiceFor() {
  final s = DefaultAnimationService();
  s.register(k6AnimationKey, AnimationKind.oneShot);
  return s;
}
