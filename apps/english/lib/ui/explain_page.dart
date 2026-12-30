import '../feedback_entry.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/story_film/story_film_all.dart';
import 'package:shared/story_film/story_film_view.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/english_assets.dart';
import '../data/english_edition.dart';
import 'explain_screens.dart';

/// 英语讲解清单位置（EN-T-322）。
String explainManifestAsset() =>
    '${englishEditionBase('assets/data')}/explain_manifest.json';

/// 单元代码（如「Unit 1」）＋课号（1～3）→ 讲解清单里的课号（如 u1-a）。
String? explainLessonId(String unitCode, int lessonNumber) {
  final m = RegExp(
    r'^unit\s*(\d+)$',
    caseSensitive: false,
  ).firstMatch(unitCode.trim());
  if (m == null || lessonNumber < 1 || lessonNumber > 3) return null;
  return 'u${m.group(1)}-${String.fromCharCode(0x60 + lessonNumber)}';
}

/// 成片清单位置（EN-T-412）；内容与 docs/data/english-film-manifest.json 一致（测试核对）。
String filmManifestAsset() =>
    '${englishEditionBase('assets/data')}/film_manifest.json';

/// 决定 0095 第 4 条：成片清单「已定稿」即放行时，审核人一栏写的固定标记（不是人名，不代填真人签名）。
const englishSelfCheckMark = '自查定稿，未经真人签字';

/// 按成片清单改写一课的讲解片（EN-T-412）：
/// 「已定稿」→ 用清单里的文件名（带版本）生成可播片；「待片」→ 不带片，走文字兜底。
/// 换版本只改清单数据，不改代码。清单没有这一课时原样返回。
ExplainLesson applyFilmManifest(ExplainLesson lesson, Object? filmManifest) {
  if (filmManifest is! Map) return lesson;
  for (final e in (filmManifest['lessons'] as List? ?? const [])) {
    if (e is! Map || e['lessonId'] != lesson.lessonId) continue;
    final f = e['explain'];
    final file = f is Map ? f['fileName'] as String? : null;
    final ok =
        f is Map && f['status'] == '已定稿' && file != null && file.isNotEmpty;
    final base = lesson.clips.isNotEmpty ? lesson.clips.first : null;
    return ExplainLesson(
      lessonId: lesson.lessonId,
      title: lesson.title,
      script: lesson.script,
      demo: lesson.demo,
      clips: !ok
          ? const []
          : [
              ExplainClip(
                id: '${lesson.lessonId}-v${f['version']}',
                lessonId: lesson.lessonId,
                scriptPath: base?.scriptPath ?? '',
                videoPath: file,
                duration: base?.duration ?? Duration.zero,
                reviewedBy: englishSelfCheckMark,
                reviewedAt: DateTime.tryParse(
                  (filmManifest['updated'] as String?) ?? '',
                ),
                captions: base?.captions ?? const [],
                // 决定 0095：单元片挂到多课时只放本课这一段；没填就从头放。
                start: ExplainClip.secToDuration(f['startSec']),
                end: ExplainClip.secToDuration(f['endSec']),
              ),
            ],
    );
  }
  return lesson;
}

/// 读讲解清单取一课，再按成片清单改写；读不到、解析失败或没有这一课都返回 null（直接进分屏学习）。
Future<ExplainLesson?> loadExplainLesson(
  String unitCode,
  int lessonNumber,
) async {
  final id = explainLessonId(unitCode, lessonNumber);
  if (id == null) return null;
  try {
    final raw = jsonDecode(
      await englishBundle.loadString(explainManifestAsset()),
    );
    final lesson = ExplainManifest.tryFromJson(raw)?.lesson(id);
    if (lesson == null) return null;
    try {
      return applyFilmManifest(
        lesson,
        jsonDecode(await englishBundle.loadString(filmManifestAsset())),
      );
    } catch (_) {
      return lesson;
    }
  } catch (_) {
    return null;
  }
}

/// 「学」页讲解（EN-T-322）：共通讲解播放器；缺片时文字兜底；内容在宽屏居中限宽。
/// 点「学会了」返回 true。
class ExplainPage extends StatefulWidget {
  const ExplainPage({super.key, required this.lesson, this.backendFactory});

  final ExplainLesson lesson;
  final StoryFilmBackendFactory? backendFactory;

  @override
  State<ExplainPage> createState() => _ExplainPageState();
}

/// 包一层后端：打开失败时通知页面，页面改回原来的图标卡片分屏讲解（EN-T-554）。
class _ProbeBackend implements StoryFilmBackend, StoryFilmViewProvider {
  _ProbeBackend(this._inner, this._onOpenFailed);
  final StoryFilmBackend _inner;
  final VoidCallback _onOpenFailed;

  /// 透传内层后端的画面（EN-T-676）；内层没有画面时给空盒。
  @override
  Widget buildView() {
    final i = _inner;
    return i is StoryFilmViewProvider
        ? (i as StoryFilmViewProvider).buildView()
        : const SizedBox.shrink();
  }

  @override
  Future<void> open(Uri uri) async {
    try {
      await _inner.open(uri);
    } catch (_) {
      _onOpenFailed();
      rethrow;
    }
  }

  @override
  Future<void> play() => _inner.play();
  @override
  Future<void> pause() => _inner.pause();
  @override
  Future<void> seekTo(Duration position) => _inner.seekTo(position);
  @override
  Duration get position => _inner.position;
  @override
  Duration get duration => _inner.duration;
  @override
  bool get isPlaying => _inner.isPlaying;
  @override
  bool get isFinished => _inner.isFinished;
  @override
  void addListener(void Function() listener) => _inner.addListener(listener);
  @override
  void removeListener(void Function() listener) =>
      _inner.removeListener(listener);
  @override
  Future<void> dispose() => _inner.dispose();
}

class _ExplainPageState extends State<ExplainPage> {
  ExplainLesson get lesson => widget.lesson;
  bool _openFailed = false;

  static StoryFilmBackend _defaultBackend() => VideoPlayerStoryFilmBackend();

  /// 有可播的片、片地址能解析出来、且没打开失败，才放片；否则一律用原来的图标卡片讲解。
  bool get _canPlay {
    final clip = lesson.playableClip;
    if (clip == null || _openFailed) return false;
    return StoryFilmConfig.resolve(clip.videoPath) != null;
  }

  StoryFilmBackend _backend() =>
      _ProbeBackend((widget.backendFactory ?? _defaultBackend)(), () {
        if (!mounted || _openFailed) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _openFailed = true);
        });
      });

  @override
  Widget build(BuildContext context) {
    // 与分屏学习页同一套页头（课名 + 学练闯），讲解是「学」的第一步，不另写进度。
    return LessonScaffold(
      subject: 'english',
      title: lesson.title,
      phase: 0,
      onClose: () => Navigator.of(context).maybePop(),
      report: englishReportButton(gameId: 'explain'),
      body: !_canPlay
          ? _screens(context)
          : ExplainPlayer(
              key: const Key('english-explain'),
              lesson: lesson,
              backendFactory: _backend,
              onDone: () => Navigator.of(context).pop(true),
            ),
    );
  }

  /// 缺片时的分屏讲解（EN-T-451）：青蛙与气泡并排的舞台卡，三屏讲解（宽屏并排）与演示在卡内，
  /// 「学会了」固定在底部居中，不盖内容；矮屏放不下才在页内滚动。
  Widget _screens(BuildContext context) {
    final demo = lesson.demo;
    final frog =
        SceneAssets.character('en_frog_explain') ??
        const Mascot(MascotPose.think);
    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 960;
        final compact = box.maxHeight < 470;
        Widget inner() => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EnglishExplainScreens(lesson: lesson, horizontal: wide),
            if (demo != null) ExplainDemoView(spec: demo),
          ],
        );
        final card = StageCard(
          key: const Key('explain-stage'),
          bubble: '先看一遍讲解，再动手试一试',
          bubbleBeside: true,
          characterSize: compact ? 56 : (wide ? 112 : 80),
          colors: const [Color(0xFFE8ECFF), Color(0xFFD3DBFF)],
          scene: frog,
          contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: LayoutBuilder(
            builder: (context, c) => c.hasBoundedHeight
                ? SingleChildScrollView(child: inner())
                : inner(),
          ),
        );
        return Column(
          key: const Key('english-explain'),
          children: [
            Expanded(
              child: compact ? SingleChildScrollView(child: card) : card,
            ),
            const SizedBox(height: 8),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: LxButton.primary(
                  key: const Key('explain-done'),
                  label: '学会了',
                  onPressed: () => Navigator.of(context).pop(true),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
