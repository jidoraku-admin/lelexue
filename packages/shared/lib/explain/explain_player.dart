/// 通用讲解播放器（S-63-c，0082、0083）。
/// 读每课脚本＋片段清单：有已人看通过的成片就播放（复用 [StoryFilmBackend]，视频视图由接入方放在上方），
/// 缺片、未人看、地址无法解析或打开失败时显示文字讲解（是什么/为什么/演示）兜底；
/// 课有互动演示数据时，在下方显示对应模板。不含任何一科内容。
///
/// 决定 0095：
/// - 片子画面里已有字幕，外挂字幕文件（清单里的 subtitle/subtitleFile）只作登记与无障碍备用，本播放器不叠加显示。
/// - 片段带起止秒数（[ExplainClip.start]/[ExplainClip.end]）时，进课只放本课这一段：打开后定位到起点，
///   播到止点自动暂停，「重看」回到起点；另有「看整部」入口从头放整部片，可再点「只看本课」回到本段。
library explain_player;

import 'package:material_ui/material_ui.dart';

import '../story_film/story_film.dart';
import '../story_film/story_film_view.dart';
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
    this.stepPrevLabel = '上一步',
    this.stepNextLabel = '下一步',
    this.coverBuilder,
  });

  /// 封面画面（可选）：给了就用它代替按片子地址推出的同名 jpg，如各课用自己的课图。
  final WidgetBuilder? coverBuilder;

  /// 分步演示自带前后按钮的文字（默认「上一步/下一步」）；嵌在带「上一屏/下一屏」的页里时改词区分。
  final String stepPrevLabel;
  final String stepNextLabel;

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

  /// 点了「看整部」：不再限制在本课这一段。
  bool _whole = false;

  /// 外挂字幕开关。片子画面里已有字幕，默认不叠加（决定 0095），有字幕数据时可手动打开。
  bool _subs = false;

  /// 可点选演示已做对：下方的「下一步」代替「学会了」，不重复显示。
  bool _demoDone = false;

  /// 已经开始播放过：之后撤掉「点这里开始看」的封面。
  bool _everPlayed = false;

  ExplainClip? get _clip => widget.lesson.playableClip;

  /// 本课这段的起点（没填或看整部时为 0）。
  Duration get _start => _whole
      ? Duration.zero
      : (_seg > 0
          ? _clip!.more[_seg - 1].start
          : (_clip?.start ?? Duration.zero));

  /// 当前放第几段（0 是 start/end 这一段，其后是 more 里的各段）。
  int _seg = 0;

  /// 本课这段的止点（没填、不合理或看整部时为 null，放到结尾）。
  Duration? get _end {
    final e = _whole
        ? null
        : (_seg > 0 ? _clip!.more[_seg - 1].end : _clip?.end);
    if (e == null || e <= _start) return null;
    return e;
  }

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
      await b.open(uri).timeout(kFilmOpenTimeout); // 只打开，不自动播放
      if (_start > Duration.zero) await b.seekTo(_start); // 本课这段的起点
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

  /// 片子打不开时点「重试」：丢掉旧后端，重新打开。
  void _retry() {
    final clip = _clip;
    if (clip == null) return;
    final old = _backend;
    if (old != null) {
      old.removeListener(_tick);
      old.dispose();
      _backend = null;
    }
    setState(() {
      _failed = false;
      _ready = false;
      _everPlayed = false;
    });
    _open(clip);
  }

  void _tick() {
    final b = _backend, e = _end;
    if (b != null && b.isPlaying) _everPlayed = true;
    // 播到本课这段的止点：自动暂停（不往下放别的课）
    if (b != null && e != null && b.isPlaying && b.position >= e) {
      if (!_whole && _seg < (_clip?.more.length ?? 0)) {
        _seg++; // 本课还有后续段：接着放下一段
        _guard(() => b.seekTo(_start));
      } else {
        _guard(b.pause);
      }
    }
    if (mounted) setState(() {});
  }

  /// 本课这段已放完（停在止点或之后）。
  bool _atEnd(StoryFilmBackend b) {
    final e = _end;
    return e != null && b.position >= e;
  }

  Future<void> _playFromStart(StoryFilmBackend b) => _guard(() async {
        _seg = 0;
        await b.seekTo(_start);
        await b.play();
      });

  void _setWhole(StoryFilmBackend b, bool whole) {
    setState(() {
      _whole = whole;
      _seg = 0;
    });
    if (whole) {
      _playFromStart(b); // 用户点了「看整部」才放，从头开始
    } else {
      _guard(() async {
        await b.pause();
        await b.seekTo(_start);
      });
    }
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

  /// 封面图地址（同名 jpg）；没配置片子地址或不是 mp4 时为 null。
  Uri? _coverUri() {
    final c = _clip?.coverPath;
    return c == null ? null : StoryFilmConfig.resolve(c);
  }

  Widget _video(StoryFilmBackend b) {
    final clip = _clip!;
    final total = b.duration > Duration.zero ? b.duration : clip.duration;
    final pos = b.position;
    // 进度条只覆盖本课这一段（看整部时是整部）
    final lo = _start.inMilliseconds.toDouble();
    final hiMs = (_end ?? total).inMilliseconds.toDouble();
    final hi = hiMs > lo ? hiMs : lo + 1;
    final subtitle = clip.subtitleAt(pos);
    final view = b is StoryFilmViewProvider
        ? (b as StoryFilmViewProvider).buildView()
        : null;
    return Column(children: [
      // 画面：后端能给视图时放在进度条上方，16:9 且高度受限，小屏下按钮仍在可视范围内
      if (view != null)
        Center(
          child: ConstrainedBox(
            // 画面占满标题、进度条、按钮之外的剩余高度（至少 200），等比居中
            constraints: BoxConstraints(
                maxHeight: (MediaQuery.of(context).size.height - 330)
                    .clamp(200.0, 640.0)),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(fit: StackFit.expand, children: [
                ColoredBox(
                  key: const Key('explainVideoView'),
                  color: const Color(0xFF000000),
                  child: Center(child: view),
                ),
                // 还没播放过：盖一层浅色封面和大播放按钮，不让孩子对着一整块黑屏
                if (!_everPlayed && !b.isPlaying)
                  Material(
                    key: const Key('explainVideoCover'),
                    color: LxColors.explainBg,
                    child: InkWell(
                      onTap: () {
                        setState(() => _everPlayed = true);
                        _guard(b.play);
                      },
                      child: Stack(fit: StackFit.expand, children: [
                        if (widget.coverBuilder != null)
                          widget.coverBuilder!(context)
                        else if (_coverUri() case final cover?)
                          Image.network(cover.toString(),
                              key: const Key('explainVideoCoverImage'),
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  const SizedBox.shrink()),
                        // 提示放在画面底部居中、带半透明深色底，不压封面上的文字。
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Container(
                              key: const Key('explainVideoCoverHint'),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xB3000000),
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.play_circle_fill,
                                        size: 32, color: Colors.white),
                                    SizedBox(width: 8),
                                    Text('点这里开始看',
                                        style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white)),
                                  ]),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      if (clip.subtitles.isNotEmpty) ...[
        if (_subs)
          Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.all(8),
            alignment: Alignment.center,
            child: Text(subtitle ?? '',
                key: const Key('explainSubtitle'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, color: LxColors.text)),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const Key('explainSubtitleToggle'),
            onPressed: () => setState(() => _subs = !_subs),
            child: Text(_subs ? '隐藏字幕' : '显示字幕'),
          ),
        ),
      ],
      Slider(
        key: const Key('explainSeek'),
        value: pos.inMilliseconds.toDouble().clamp(lo, hi).toDouble(),
        min: lo,
        max: hi,
        onChanged: (v) =>
            _guard(() => b.seekTo(Duration(milliseconds: v.round()))),
      ),
      if (!_whole && clip.more.isNotEmpty)
        Align(
          alignment: Alignment.centerLeft,
          child: Text('第 ${_seg + 1} 段 / 共 ${clip.more.length + 1} 段',
              key: const Key('explainSegmentLabel'),
              style: const TextStyle(fontSize: 13, color: LxColors.text)),
        ),
      Row(children: [
        Expanded(
          flex: 4,
          child: LxButton.primary(
              label: b.isPlaying ? '暂停' : (pos > _start ? '继续' : '播放'),
              onPressed: () {
                if (b.isPlaying) {
                  _guard(b.pause);
                } else if (_atEnd(b)) {
                  _playFromStart(b); // 本段放完再点：从本段起点重放
                } else {
                  _guard(b.play);
                }
              }),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 4,
          child: LxButton.secondary(
              label: '重看', onPressed: () => _playFromStart(b)),
        ),
        // 三个按钮同排：手机 360×640 下少占一行，「看整部」不再被底部「下一屏」遮住。
        if (clip.hasRange) ...[
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: LxButton.secondary(
              key: Key(_whole ? 'explainLessonPart' : 'explainWholeFilm'),
              label: _whole ? '只看本课' : '看整部',
              onPressed: () => _setWhole(b, !_whole),
            ),
          ),
        ],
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
          const Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircularProgressIndicator(),
            SizedBox(height: 8),
            Text('正在准备片子…',
                key: Key('explainLoading'),
                style: TextStyle(fontSize: 16, color: LxColors.text)),
          ]))
        else if (showVideo)
          _video(b)
        else ...[
          if (_clip != null) ...[
            const Text('片子暂时打不开，先看文字讲解，也可以重试。',
                key: Key('explainOpenFailed'),
                style: TextStyle(fontSize: 16, color: LxColors.text)),
            const SizedBox(height: 6),
            LxButton.secondary(
                key: const Key('explainRetry'), label: '重试', onPressed: _retry),
            const SizedBox(height: 8),
          ],
          _text(),
        ],
        if (demo != null) ...[
          const SizedBox(height: 12),
          ExplainDemoView(
            spec: demo,
            stepPrevLabel: widget.stepPrevLabel,
            stepNextLabel: widget.stepNextLabel,
            onNext: widget.onDone,
            onCorrect: () => setState(() => _demoDone = true),
          ),
        ],
        if (widget.onDone != null && !_demoDone) ...[
          const SizedBox(height: 12),
          LxButton.primary(label: '学会了', onPressed: widget.onDone),
        ],
      ]),
    );
  }
}
