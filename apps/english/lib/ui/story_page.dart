import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../data/speech_player.dart';
import '../data/story_loader.dart';
import '../domain/story_player.dart';

/// 故事播放页（WBS 6.5，EN-T-029）：分镜图 + 配音 + 双语字幕。
/// 每段可跳过、可重看，不计分、不弹题（R-1）。
class StoryPage extends StatefulWidget {
  const StoryPage({super.key, this.playerName = '', this.loader});

  final String playerName;

  /// 测试可注入数据；默认读 U1 故事。
  final Future<StoryData> Function()? loader;

  @override
  State<StoryPage> createState() => _StoryPageState();
}

class _StoryPageState extends State<StoryPage> {
  late final Future<StoryData> _future = (widget.loader ?? StoryData.loadU1)();
  StoryPlayer? _player;
  StoryData? _data;
  Timer? _timer;
  AudioPlayer? _audio;

  @override
  void dispose() {
    _timer?.cancel();
    _audio?.dispose();
    super.dispose();
  }

  void _init(StoryData data) {
    _data = data;
    _player = StoryPlayer(data.segments, playerName: widget.playerName);
    _arm();
  }

  /// 按当前镜头时长自动推进，并播放配音。
  void _arm() {
    _timer?.cancel();
    final p = _player!;
    final cue = p.currentCue;
    if (p.isFinished || cue == null) return;
    _playVoice(cue.shot);
    _timer = Timer(cue.duration, () {
      if (!mounted) return;
      setState(p.next);
      _arm();
    });
  }

  Future<void> _playVoice(String shot) async {
    if (!SpeechPlayer.enabled) return;
    final voice = _data?.assets[shot]?.voice;
    try {
      _audio ??= AudioPlayer();
      await _audio!.stop();
      if (voice != null) await _audio!.play(AssetSource(voice));
    } catch (_) {
      // 配音失败不影响观看。
    }
  }

  void _act(void Function(StoryPlayer p) f) {
    setState(() => f(_player!));
    _arm();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('故事')),
      body: FutureBuilder<StoryData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('加载失败：${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (_player == null) _init(snapshot.requireData);
          return _body(_player!, _data!);
        },
      ),
    );
  }

  Widget _body(StoryPlayer p, StoryData data) {
    if (p.isFinished) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('故事看完了'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final i in p.seenSegments.toList()..sort())
                  OutlinedButton(
                    onPressed: () => _act((p) => p.replaySegment(i)),
                    child: Text('重看第 ${i + 1} 段'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('继续'),
            ),
          ],
        ),
      );
    }
    final cue = p.currentCue!;
    final asset = data.assets[cue.shot]!;
    return Column(
      children: [
        Expanded(child: SvgPicture.asset(asset.art, fit: BoxFit.contain)),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              if (cue.en.isNotEmpty)
                Text(cue.en, style: Theme.of(context).textTheme.titleLarge),
              if (cue.zh.isNotEmpty) Text(cue.zh),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton(
                onPressed: () => _act((p) => p.replaySegment(p.segmentIndex)),
                child: const Text('重看本段'),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => _act((p) => p.skipSegment()),
                child: const Text('跳过本段'),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => _act((p) => p.skipAll()),
                child: const Text('跳过全部'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
