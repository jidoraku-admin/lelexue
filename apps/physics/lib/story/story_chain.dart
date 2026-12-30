// 赛道测速动画故事串联（PH-114-c，Refs #5）：A1–A5 段间自动衔接，经 S-12-d 封装（AnimationService）调用（0023 第 5 条）。
// 任一段点「跳过」即结束整条故事；跳过与播完都不影响学习进度（§2.1）。
import 'package:material_ui/material_ui.dart';
import 'package:shared/animation/animation.dart';
import 'package:shared/animation/animation_impl.dart';

import '../audio/story_voice.dart';
import '../concept/concept_player.dart';
import 'race_story.dart';

/// 动画故事的资源键（登记见 [storyServiceFor]）。
final storyAnimationKey = AnimationKey('physics.ch01.story_race');

/// 第二章「回声山谷」动画故事的资源键（PH-206）。
final echoAnimationKey = AnimationKey('physics.ch02.story_echo');

/// 第二章故事服务：登记为一次性动画，无引擎时回退 widget。
AnimationService echoServiceFor() {
  final s = DefaultAnimationService();
  s.register(echoAnimationKey, AnimationKind.oneShot);
  return s;
}

/// 第三章「雾凇工坊」动画故事的资源键（PH-306）。
final frostAnimationKey = AnimationKey('physics.ch03.story_frost');

/// 第三章故事服务：登记为一次性动画，无引擎时回退 widget。
AnimationService frostServiceFor() {
  final s = DefaultAnimationService();
  s.register(frostAnimationKey, AnimationKind.oneShot);
  return s;
}

/// 默认服务：登记为一次性动画，无引擎时回退 widget。
AnimationService storyServiceFor() {
  final s = DefaultAnimationService();
  s.register(storyAnimationKey, AnimationKind.oneShot);
  return s;
}

class StoryChain extends StatefulWidget {
  const StoryChain({
    super.key,
    required this.segments,
    required this.service,
    this.animationKey,
    this.onFinished,
    this.voiceDir,
    this.voice,
  });

  final List<StorySegment> segments;
  final AnimationService service;
  final AnimationKey? animationKey;

  /// 全部播完或被跳过后回调；参数 true 表示被跳过。
  final void Function(bool skipped)? onFinished;

  /// 配音目录名（如 ch2、ch3），为空则不播配音（PH-IN-183）。
  final String? voiceDir;
  final StoryVoice? voice;

  @override
  State<StoryChain> createState() => _StoryChainState();
}

class _StoryChainState extends State<StoryChain> {
  int _index = 0;

  void _onSegmentDone(bool skipped) {
    if (skipped || _index + 1 >= widget.segments.length) {
      widget.onFinished?.call(skipped);
    } else {
      setState(() => _index++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final seg = widget.segments[_index];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text('${_index + 1} / ${widget.segments.length}　${seg.title}'),
        ),
        ConceptPlayer(
          key: ValueKey(seg.id),
          segment: seg,
          animationKey: widget.animationKey ?? storyAnimationKey,
          service: widget.service,
          onFinished: _onSegmentDone,
          voiceDir: widget.voiceDir,
          voice: widget.voice,
        ),
      ],
    );
  }
}
