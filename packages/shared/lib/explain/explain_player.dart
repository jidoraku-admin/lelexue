/// 通用讲解播放器（S-63-c，0082、0083）。
/// 读每课脚本＋片段清单：有已人看通过的成片就播放（复用 [StoryFilmBackend]，视频视图由接入方放在上方），
/// 缺片、未人看、地址无法解析或打开失败时显示文字讲解（是什么/为什么/演示）兜底；
/// 课有互动演示数据时，在下方显示对应模板。不含任何一科内容。
library explain_player;

import 'package:material_ui/material_ui.dart';

import '../story_film/story_film.dart';
import '../widgets/lx_frame.dart';
import '../widgets/lx_ui.dart';
import '../widgets/ui_kit.dart';
import 'explain.dart';
import 'explain_demo.dart';

class ExplainPlayer extends StatefulWidget {
  const ExplainPlayer({
    super.key,
    required this.lesson,
    required this.backendFactory,
    this.onDone,
  });

  final ExplainLesson lesson;
  final StoryFilmBackendFactory backendFactory;

  /// 点「学会了」。
  final VoidCallback? onDone;

  @override
  State<ExplainPlayer> createState() => _ExplainPlayerState();
}

class _ExplainPlayerState extends State<ExplainPlayer> {
  StoryFilmBackend? _backend;
  bool _ready = false;
  bool _failed = false;

  ExplainClip? get _clip => widget.lesson.playableClip;

  @override
  void initState() {
    super.initState();
    if (_clip == null) {
      _failed = true;
    } else {
      _open(_clip!);
    }
  }

  Future<void> _open(ExplainClip clip) async {
    final uri = StoryFilmConfig.resolve(clip.videoPath);
    if (uri == null) return _fail();
    try {
      final b = widget.backendFactory();
      _backend = b;
      await b.open(uri); // 只打开，不自动播放
      if (!mounted) return;
      b.addListener(_tick);
      setState(() => _ready = true);
    } catch (_) {
      _fail();
    }
  }

  void _fail() {
    if (_failed) return;
    _failed = true;
    if (mounted) setState(() {});
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    final b = _backend;
    if (b != null) {
      b.removeListener(_tick);
      b.dispose();
    }
    super.dispose();
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      _fail();
    }
  }

  Widget _video(StoryFilmBackend b) {
    final clip = _clip!;
    final total = b.duration > Duration.zero ? b.duration : clip.duration;
    final pos = b.position;
    return Column(children: [
      Slider(
        key: const Key('explainSeek'),
        value: pos.inMilliseconds.clamp(0, total.inMilliseconds).toDouble(),
        max: total.inMilliseconds <= 0 ? 1 : total.inMilliseconds.toDouble(),
        onChanged: (v) =>
            _guard(() => b.seekTo(Duration(milliseconds: v.round()))),
      ),
      Row(children: [
        Expanded(
          child: LxButton.primary(
              label: b.isPlaying ? '暂停' : (pos > Duration.zero ? '继续' : '播放'),
              onPressed: () => _guard(b.isPlaying ? b.pause : b.play)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: LxButton.secondary(
              label: '重看',
              onPressed: () => _guard(() async {
                    await b.seekTo(Duration.zero);
                    await b.play();
                  })),
        ),
      ]),
    ]);
  }

  Widget _text() {
    final l = widget.lesson;
    return Column(
        key: const Key('explainTextFallback'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final s in l.script.sections) ...[
            Text(s.key,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: LxColors.text)),
            Text(s.value,
                style: const TextStyle(
                    fontSize: UiTokens.bodyFont, color: LxColors.text)),
            const SizedBox(height: 8),
          ],
        ]);
  }

  @override
  Widget build(BuildContext context) {
    final b = _backend;
    final showVideo = !_failed && _ready && b != null;
    final waiting = !_failed && !_ready;
    final demo = widget.lesson.demo;
    return LxCenteredScroll(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.lesson.title,
            style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: LxColors.text)),
        const SizedBox(height: 8),
        if (waiting)
          const Center(child: CircularProgressIndicator())
        else if (showVideo)
          _video(b)
        else
          _text(),
        if (demo != null) ...[
          const SizedBox(height: 12),
          ExplainDemoView(spec: demo),
        ],
        if (widget.onDone != null) ...[
          const SizedBox(height: 12),
          LxButton.primary(label: '学会了', onPressed: widget.onDone),
        ],
      ]),
    );
  }
}
