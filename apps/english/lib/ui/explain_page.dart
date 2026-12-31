import '../feedback_entry.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/story_film/story_film_all.dart';
import 'package:shared/story_film/story_film_view.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/english_assets.dart';
import '../data/english_edition.dart';
import '../domain/learn_pictures.dart';
import 'explain_screens.dart';
import 'lesson_scene_image.dart';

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
                // 一课在片里被别的课隔开时，后面还有几段（第一段放完自动接下一段）。
                more: ExplainSegment.listFromJson(f['moreSegments']),
              ),
            ],
    );
  }
  return lesson;
}

/// 单元里「字母」那部讲解片（成片清单 unitFilms，kind=字母）；没有、没定稿或读不到返回 null。
/// 字母页不属于任何一课，所以单独成一部，不挂到三课里。
Future<ExplainLesson?> loadLettersFilm(String unitCode) =>
    loadUnitFilm(unitCode, '字母');

/// 单元里 Reading time 那部讲解片（kind=阅读），选看。
Future<ExplainLesson?> loadReadingFilm(String unitCode) =>
    loadUnitFilm(unitCode, '阅读');

/// 第 7 单元「复习单元」那部讲解片（kind=复习单元），放在复习与附录页，选看。
Future<ExplainLesson?> loadReviewFilm() => loadUnitFilm(null, '复习单元');

const _unitFilmWhy = {
  '字母': ('letters', '先听老师讲字母的名称和发音，再回到页面里练。'),
  '阅读': ('reading', '先听老师带着读一遍短文，再回到页面里读、做题。'),
  '复习单元': ('review', '先听老师带着回顾一遍，再回到页面里练。'),
};

/// 成片清单 unitFilms 里按「单元＋类别」取一部已定稿的单元片；这些片不属于任何一课，选看、不影响进度。
/// [unitCode] 为空时取清单里这一类别的第一部（复习单元片不挂在某个单元页下）。
Future<ExplainLesson?> loadUnitFilm(String? unitCode, String kind) async {
  final m = unitCode == null
      ? null
      : RegExp(
          r'^unit\s*(\d+)$',
          caseSensitive: false,
        ).firstMatch(unitCode.trim());
  final meta = _unitFilmWhy[kind];
  if (meta == null || (unitCode != null && m == null)) return null;
  try {
    final raw = jsonDecode(await englishBundle.loadString(filmManifestAsset()));
    if (raw is! Map) return null;
    for (final e in (raw['unitFilms'] as List? ?? const [])) {
      if (e is! Map || e['kind'] != kind) continue;
      final unit = (e['unit'] as String?) ?? '';
      if (m != null && unit != 'u${m.group(1)}') continue;
      final f = e['film'];
      final file = f is Map ? f['fileName'] as String? : null;
      if (f is! Map || f['status'] != '已定稿' || file == null || file.isEmpty) {
        return null;
      }
      final title = (e['title'] as String?) ?? kind;
      final id = '$unit-${meta.$1}';
      return ExplainLesson(
        lessonId: id,
        title: title,
        script: ExplainScript(
          what: title,
          why: meta.$2,
          demo: '跟着片子读一读，再回到页面里练一练。',
        ),
        clips: [
          ExplainClip(
            id: '$id-v${f['version']}',
            lessonId: id,
            scriptPath: '',
            videoPath: file,
            duration: Duration.zero,
            reviewedBy: englishSelfCheckMark,
            reviewedAt: DateTime.tryParse((raw['updated'] as String?) ?? ''),
            start: ExplainClip.secToDuration(f['startSec']),
            end: ExplainClip.secToDuration(f['endSec']),
          ),
        ],
      );
    }
  } catch (_) {}
  return null;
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
    final wide = MediaQuery.of(context).size.width > 800;
    return Scaffold(
      appBar: AppBar(
        title: const Text('先听讲解'),
        actions: [englishReportButton(gameId: 'explain')],
      ),
      body: LxContentFrame(
        maxWidth: 960,
        child: Padding(
          padding: EdgeInsets.all(wide ? 32 : 16),
          child: !_canPlay
              ? _screens(context)
              : ExplainPlayer(
                  key: const Key('english-explain'),
                  lesson: lesson,
                  backendFactory: _backend,
                  // 封面用本课课图（同一单元三课共用一张片子封面会对不上课）。
                  coverBuilder: lessonSceneAsset(lesson.lessonId) == null
                      ? null
                      : (_) => Center(
                          child: LessonSceneImage(
                            key: const Key('explain-cover-scene'),
                            lessonId: lesson.lessonId,
                          ),
                        ),
                  onDone: () => Navigator.of(context).pop(true),
                ),
        ),
      ),
    );
  }

  /// 缺片时的分屏讲解（EN-T-451）：每屏配图＋喇叭，演示可点，最后「学会了」。
  Widget _screens(BuildContext context) {
    final demo = lesson.demo;
    return SingleChildScrollView(
      key: const Key('english-explain'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lesson.title,
            style: TextStyle(
              fontFamily: LxTheme.fontFamily,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: LxColors.text,
            ),
          ),
          const SizedBox(height: 8),
          EnglishExplainScreens(lesson: lesson),
          if (demo != null) ExplainDemoView(spec: demo),
          const SizedBox(height: 12),
          LxButton.primary(
            label: '学会了',
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
  }
}
