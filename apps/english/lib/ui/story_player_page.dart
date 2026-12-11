import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../data/speech_player.dart';
import '../data/story_repository.dart';
import '../domain/story_player.dart';

/// 故事播放器（WBS 6.5）：镜头图 + 配音 + 双语字幕（中文在英文下方）。
/// 可跳过本段/整个故事、可重看，不计分、段末不弹题（R-1）。
class StoryPlayerPage extends StatefulWidget {
  const StoryPlayerPage({
    super.key,
    this.playerName = '',
    this.segments,
    this.title,
    this.artPathOf = StoryRepository.artPath,
    this.voiceOf,
  });

  final String playerName;

  /// 自定义页标题（如开场）；为空则用段标题。
  final String? title;

  /// 镜头图路径；voiceOf 为空时用 Unit 1 配音路径。
  final String Function(String shot) artPathOf;
  final String? Function(String shot)? voiceOf;

  /// 测试可直接传入；为空则读取 Unit 1 故事数据。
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
      const StoryRepository().load().then((s) {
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
      await _audio!.play(AssetSource(voice));
    } catch (_) {
      // 无配音的镜头或音频失败，只显示字幕。
    }
  }

  void _advance(void Function() action) {
    if (!mounted) return;
    setState(action);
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
          if (p != null && !p.isFinished)
            TextButton(
              key: const Key('story-skip-all'),
              onPressed: () => _advance(p.skipAll),
              child: const Text('跳过'),
            ),
        ],
      ),
      body: p == null
          ? const Center(child: CircularProgressIndicator())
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
            child: SvgPicture.asset(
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
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                if (cue.zh.isNotEmpty)
                  Text(
                    cue.zh,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextButton(
              key: const Key('story-skip-segment'),
              onPressed: () => _advance(p.skipSegment),
              child: const Text('跳过本段'),
            ),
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
          const Text('故事看完啦！', style: TextStyle(fontSize: 22)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (var i = 0; i < p.segments.length; i++)
                OutlinedButton(
                  key: Key('story-replay-$i'),
                  onPressed: () => _advance(() => p.replaySegment(i)),
                  child: Text('重看：${p.segments[i].title}'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: const Text('返回'),
          ),
        ],
      ),
    );
  }
}
