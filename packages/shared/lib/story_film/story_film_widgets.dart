import 'package:material_ui/material_ui.dart';

import '../feedback/feedback.dart';
import '../widgets/lx_ui.dart';
import '../widgets/ui_kit.dart';
import 'story_film.dart';

String _fmt(Duration d) {
  final s = d.inSeconds;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

const Widget _defaultCoverFallback = ColoredBox(
    color: LxColors.outline,
    child: Icon(Icons.play_circle_fill, color: LxColors.text, size: 32));

/// 单元页最上方的「看故事」卡片：封面、片名、时长。点开才播放（0043：不自动播放）。
/// [film] 为 null 时不占位、不显示。
class StoryFilmCard extends StatelessWidget {
  const StoryFilmCard({
    super.key,
    required this.film,
    required this.onOpen,
    this.fallbackCover,
  });

  final StoryFilm? film;

  /// 封面图读不到时用它代替灰块（如本单元场景图）；不传仍是灰底播放图标。
  final Widget? fallbackCover;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final f = film;
    if (f == null) return const SizedBox.shrink();
    final fallback = fallbackCover ?? _defaultCoverFallback;
    final coverPath = f.effectiveCoverUrl;
    final cover = coverPath == null ? null : StoryFilmConfig.resolve(coverPath);
    return Semantics(
      button: true,
      label: '看故事：${f.title}',
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(UiTokens.cardRadius),
        child: Container(
          constraints: const BoxConstraints(minHeight: UiTokens.minTouch),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: LxColors.explainBg,
            borderRadius: BorderRadius.circular(UiTokens.cardRadius),
          ),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 96,
                height: 60,
                child: cover == null
                    ? (fallbackCover ?? fallback)
                    : Image.network(cover.toString(),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            fallbackCover ?? fallback),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('看故事',
                        style: TextStyle(
                            fontSize: UiTokens.bodyFont,
                            color: LxColors.textSecondary)),
                    Text(f.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: LxColors.text)),
                    Text(_fmt(f.duration),
                        style: const TextStyle(
                            fontSize: UiTokens.bodyFont,
                            color: LxColors.textSecondary)),
                  ]),
            ),
            const Icon(Icons.play_circle_fill,
                color: LxColors.brandStart, size: 40),
          ]),
        ),
      ),
    );
  }
}

/// 故事片页的报告问题配置：基础位置（科目、单元、课、片名）由接入方给，秒数自动带。
class StoryFilmFeedback {
  const StoryFilmFeedback({
    required this.role,
    required this.client,
    required this.context,
    this.templates = const FeedbackTemplatePack(),
  });
  final FeedbackRole role;
  final FeedbackClient client;
  final FeedbackContext context;
  final FeedbackTemplatePack templates;
}

/// 故事片播放组件：不自动播放，可暂停、跳过、重看；看完引导进第一课；
/// 字幕（决定 0095）：片子画面里已有字幕，数据里的外挂字幕默认不显示，免得叠两层；
/// 有字幕数据时给「显示字幕」开关，[showSubtitles] 为 true 时一打开就显示。
/// 地址无法解析、打开失败或播放中出错时调用 [onFallback]（退回原故事或直接进入学习）。
/// 画面本身由接入方放在本组件上方（后端的视频视图），本组件负责字幕与控制。
class StoryFilmPlayer extends StatefulWidget {
  const StoryFilmPlayer({
    super.key,
    required this.film,
    required this.backendFactory,
    required this.onFinishedGoLesson,
    required this.onFallback,
    this.onSkip,
    this.goLessonLabel = '去学第一课',
    this.feedback,
    this.showSubtitles = false,
  });

  /// 外挂字幕是否一打开就显示（默认不显示，决定 0095）。
  final bool showSubtitles;

  /// 报告问题入口（决定 0092）；为空不显示。点开时暂停并取当前秒数。
  final StoryFilmFeedback? feedback;

  final StoryFilm film;
  final StoryFilmBackendFactory backendFactory;

  /// 看完后点「去学第一课」。
  final VoidCallback onFinishedGoLesson;

  /// 加载失败：由接入方退回替代内容。
  final VoidCallback onFallback;

  /// 点「跳过」；为空时跳过等同进入第一课。
  final VoidCallback? onSkip;
  final String goLessonLabel;

  @override
  State<StoryFilmPlayer> createState() => _StoryFilmPlayerState();
}

class _StoryFilmPlayerState extends State<StoryFilmPlayer> {
  StoryFilmBackend? _backend;
  bool _ready = false;
  bool _failed = false;
  late bool _subs = widget.showSubtitles;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    final uri = StoryFilmConfig.resolve(widget.film.url);
    if (uri == null) return _fail();
    try {
      final b = widget.backendFactory();
      _backend = b;
      await b.open(uri).timeout(kFilmOpenTimeout); // 只打开，不播放
      if (!mounted) return;
      b.addListener(_onTick);
      setState(() => _ready = true);
    } catch (_) {
      _fail();
    }
  }

  void _fail() {
    if (_failed) return;
    _failed = true;
    if (mounted) setState(() {});
    widget.onFallback();
  }

  /// 片子打不开时点「重试」：丢掉旧后端，重新打开。
  void _retry() {
    final old = _backend;
    if (old != null) {
      old.removeListener(_onTick);
      old.dispose();
      _backend = null;
    }
    setState(() {
      _failed = false;
      _ready = false;
    });
    _open();
  }

  void _onTick() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    final b = _backend;
    if (b != null) {
      b.removeListener(_onTick);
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

  Future<void> _replay(StoryFilmBackend b) => _guard(() async {
        await b.seekTo(Duration.zero);
        await b.play();
      });

  @override
  Widget build(BuildContext context) {
    final b = _backend;
    if (_failed) {
      // 打不开时收起成一行提示加「重试」，不占满首屏。
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          const Expanded(
            child: Text('片子暂时打不开，可以重试。',
                key: Key('storyFilmOpenFailed'),
                style: TextStyle(fontSize: 16, color: LxColors.text)),
          ),
          LxButton.secondary(
              key: const Key('storyFilmRetry'),
              label: '重试',
              expand: false,
              onPressed: _retry),
        ]),
      );
    }
    if (!_ready || b == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final pos = b.position;
    final total =
        b.duration > Duration.zero ? b.duration : widget.film.duration;
    final sub = widget.film.subtitleAt(pos);
    final fb = widget.feedback;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (fb != null)
        Align(
          alignment: Alignment.centerRight,
          child: FeedbackButton(
            role: fb.role,
            client: fb.client,
            templates: fb.templates,
            onOpen: () => _guard(b.pause),
            contextBuilder: () => fb.context.copyWith(
                positionSec: b.position.inSeconds,
                sceneId: fb.context.sceneId ?? 'film:${widget.film.id}'),
          ),
        ),
      if (_subs)
        Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.all(12),
          alignment: Alignment.center,
          child: Text(sub ?? '',
              key: const Key('storyFilmSubtitle'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, color: LxColors.text)),
        ),
      if (widget.film.cues.isNotEmpty)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const Key('storyFilmSubtitleToggle'),
            onPressed: () => setState(() => _subs = !_subs),
            child: Text(_subs ? '隐藏字幕' : '显示字幕'),
          ),
        ),
      Slider(
        key: const Key('storyFilmSeek'),
        value: pos.inMilliseconds.clamp(0, total.inMilliseconds).toDouble(),
        max: total.inMilliseconds <= 0 ? 1 : total.inMilliseconds.toDouble(),
        onChanged: (v) =>
            _guard(() => b.seekTo(Duration(milliseconds: v.round()))),
      ),
      Text('${_fmt(pos)} / ${_fmt(total)}',
          style: const TextStyle(color: LxColors.textSecondary)),
      const SizedBox(height: 8),
      if (b.isFinished) ...[
        LxButton.primary(
            label: widget.goLessonLabel, onPressed: widget.onFinishedGoLesson),
        const SizedBox(height: 8),
        LxButton.secondary(label: '重看', onPressed: () => _replay(b)),
      ] else
        Row(children: [
          Expanded(
            child: LxButton.primary(
                label: b.isPlaying ? '暂停' : (pos > Duration.zero ? '继续' : '播放'),
                onPressed: () => _guard(b.isPlaying ? b.pause : b.play)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: LxButton.secondary(label: '重看', onPressed: () => _replay(b)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: LxButton.secondary(
                label: '跳过',
                onPressed: widget.onSkip ?? widget.onFinishedGoLesson),
          ),
        ]),
    ]);
  }
}
