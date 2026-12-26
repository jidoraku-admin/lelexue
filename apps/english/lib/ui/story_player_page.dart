import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'lx_loading_view.dart';

import 'package:shared/widgets/widgets.dart';

import '../feedback_entry.dart';

import '../data/english_assets.dart';

import '../data/speech_player.dart';
import '../data/story_repository.dart';
import '../domain/story_hook.dart';
import '../domain/story_player.dart';

/// 故事播放器（WBS 6.5）：镜头图 + 配音 + 双语字幕（中文在英文下方）。
/// 可跳过本段/整个故事、可重看，不计分、段末不弹题（R-1）。
/// 传入 [hookState] 时，在断点段末停下（WBS 4.4，EN-T-021）。
class StoryPlayerPage extends StatefulWidget {
  const StoryPlayerPage({
    super.key,
    this.playerName = '',
    this.segments,
    this.title,
    this.artPathOf = StoryRepository.artPath,
    this.voiceOf,
    this.hookState,
    this.storyPath = StoryRepository.u1Path,
  });

  final String playerName;

  /// 自定义页标题（如开场）；为空则用段标题。
  final String? title;

  /// 镜头图路径；voiceOf 为空时用 Unit 1 配音路径。
  final String Function(String shot) artPathOf;
  final String? Function(String shot)? voiceOf;

  /// 断点与悬念；为空则不设断点。练习完成（已解锁）后才继续后续段。
  final StoryHookState? hookState;

  /// 没有传入 [segments] 时读取的故事数据路径，默认 Unit 1。
  final String storyPath;

  /// 测试可直接传入；为空则读取 [storyPath]。
  final List<StorySegment>? segments;

  @override
  State<StoryPlayerPage> createState() => _StoryPlayerPageState();
}

class _StoryPlayerPageState extends State<StoryPlayerPage> {
  StoryPlayer? _player;
  Timer? _timer;
  AudioPlayer? _audio;

  @override
  void initState() {
    super.initState();
    if (widget.segments != null) {
      _player = StoryPlayer(widget.segments!, playerName: widget.playerName);
      WidgetsBinding.instance.addPostFrameCallback((_) => _enterCue());
    } else {
      const StoryRepository().load(widget.storyPath).then((s) {
        if (!mounted) return;
        setState(() {
          _player = StoryPlayer(s, playerName: widget.playerName);
        });
        _enterCue();
      });
    }
  }

  void _enterCue() {
    _timer?.cancel();
    final p = _player;
    final cue = p?.currentCue;
    if (p == null || p.isFinished || cue == null) return;
    if (widget.hookState?.blocksStory ?? false) return;
    _timer = Timer(cue.duration, () => _advance(p.next));
    _playVoice(cue.shot);
  }

  Future<void> _playVoice(String shot) async {
    if (!SpeechPlayer.enabled) return;
    try {
      _audio ??= AudioPlayer();
      await _audio!.stop();
      final voice = widget.voiceOf == null
          ? StoryRepository.voiceName(shot)
          : widget.voiceOf!(shot);
      if (voice == null) return;
      await playEnglishAsset(_audio!, voice);
    } catch (_) {
      // 无配音的镜头或音频失败，只显示字幕。
    }
  }

  void _advance(void Function() action) {
    if (!mounted) return;
    final p = _player;
    final hs = widget.hookState;
    setState(() {
      final before = p?.segmentIndex ?? 0;
      final wasFinished = p?.isFinished ?? false;
      action();
      if (p == null || hs == null || wasFinished) return;
      if (p.isFinished || p.segmentIndex != before) {
        // 跳过整个故事时也停在断点，不越过断点段。
        final at = p.isFinished && before < hs.hook.breakSegment
            ? hs.hook.breakSegment
            : (p.isFinished ? p.segments.length - 1 : before);
        if (hs.onSegmentEnd(at) && p.isFinished) {
          final next = hs.hook.breakSegment + 1;
          if (next < p.segments.length) p.replaySegment(next);
        }
      }
      if (p.isFinished && hs.phase == StoryHookPhase.unlocked) {
        hs.onEpisodeEnd();
      }
    });
    _enterCue();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _audio?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = _player;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title ?? (p == null ? '故事' : p.segment.title)),
        actions: [
          englishReportButton(gameId: 'story_player'),
          if (p != null && !p.isFinished)
            LxButton.secondary(
              key: const Key('story-skip-all'),
              onPressed: () => _advance(p.skipAll),
              label: '跳过',
              expand: false,
            ),
        ],
      ),
      body: p == null
          ? const LxLoadingView()
          : (widget.hookState?.blocksStory ?? false)
          ? _buildBreak(widget.hookState!)
          : p.isFinished
          ? _buildFinished(p)
          : _buildCue(p),
    );
  }

  Widget _buildCue(StoryPlayer p) {
    final cue = p.currentCue!;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _advance(p.next),
      child: Column(
        children: [
          Expanded(
            child: SvgPicture.asset(bundle: englishBundle, 
              widget.artPathOf(cue.shot),
              key: ValueKey(cue.shot),
              fit: BoxFit.contain,
              width: double.infinity,
            ),
          ),
          Container(
            key: const Key('story-subtitle'),
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                if (cue.en.isNotEmpty)
                  Text(
                    cue.en,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: LxTheme.fontFamily,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                if (cue.zh.isNotEmpty)
                  Text(
                    cue.zh,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: LxTheme.fontFamily,
                      fontSize: 16,
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: LxButton.secondary(
              key: const Key('story-skip-segment'),
              label: '跳过本段',
              onPressed: () => _advance(p.skipSegment),
            ),
          ),
        ],
      ),
    );
  }

  /// 断点：小乐说“这下只能靠你了”，不计分，只引导去练习。
  Widget _buildBreak(StoryHookState hs) {
    return Center(
      key: const Key('story-break'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            hs.prompt ?? '',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: LxTheme.fontFamily,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          LxButton.primary(
            key: const Key('story-break-practice'),
            label: '去练习',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }

  Widget _buildFinished(StoryPlayer p) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            '故事看完啦！',
            style: TextStyle(fontFamily: LxTheme.fontFamily, fontSize: 22),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (var i = 0; i < p.segments.length; i++)
                LxButton.secondary(
                  key: Key('story-replay-$i'),
                  label: '重看：${p.segments[i].title}',
                  onPressed: () => _advance(() => p.replaySegment(i)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          LxButton.primary(
            label: '返回',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}
