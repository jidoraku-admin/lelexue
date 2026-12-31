// 按课入口页面（MA-43-c）：单元 → 课列表（星级、锁）→ 课页（该课掌握步骤按钮）。
// 数据读取与玩法打开由 entry.dart 注入，本文件只负责目录与筛选展示。
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/learning_location.dart';
import 'package:shared/progress/lesson_lamps.dart';
import 'package:shared/story_film/story_film_all.dart';
import 'package:shared/widgets/widgets.dart';

import '../unlock/island_unlock.dart' show mathUnlockAll;
import '../feedback/math_feedback.dart';
import '../layout/math_layout.dart';
import '../learn/learn_data.dart';
import '../learn/learn_page.dart';
import '../exam/math_exam_data.dart' show mathExamUnits;
import '../exam/math_exam_gate.dart';
import '../exam/math_exam_launch.dart';
import 'lesson_manifest.dart';
import 'unit_manifest.dart';
import 'final_map.dart';
import 'lesson_progress.dart';
import 'story_film_page.dart';

/// 一课里可能出现的掌握步骤（只显示有题的步骤）。
enum LessonStepKind {
  observe('基础练习（1★）'),
  apply('应用挑战（2★）'),
  net('展开图折纸盒'),
  length('条块搭长度'),
  ruler('刻度尺量一量'),
  measure('天平称一称'),
  expr('运算顺序排一排'),
  fraction('分块拼分数'),
  angle('角卡拼搭'),
  findAngle('生活里找角'),
  geometry('线的延伸'),
  fractionOps('分数条拼板'),
  pairing('搭配树'),
  placeValue('数位竖式十换一'),
  sumPick('凑数框选'),
  tilePlace('方块拼放'),
  lineClear('方块消行');

  const LessonStepKind(this.label);
  final String label;

  /// 不带星级括号的短名，用在按钮上：「下一步：应用挑战」。
  String get shortLabel => label.replaceAll(RegExp(r'（.*?）'), '');
}

/// 课页打开一个步骤时，顺手告诉步骤页「接下来是哪个活动」，结算主按钮据此写「下一步：名字」。
/// 打开步骤时同步设置，步骤页在第一个 await 之前取走并清空。
abstract final class LessonStepHint {
  static String? nextName;

  static String? take() {
    final n = nextName;
    nextName = null;
    return n;
  }
}

/// 读取某单元某步骤的全部题目数据（未筛选）；该单元没有这种步骤或读取失败时返回 null。
typedef LessonSourceReader = Future<String?> Function(
  int unitNo,
  LessonStepKind kind,
);

/// 打开一个步骤：[filteredSource] 已按本课知识点筛选。
typedef LessonStepOpener = void Function(
  LessonSpec lesson,
  LessonStepKind kind,
  String filteredSource,
  VoidCallback? openNext,
);

/// 闯关里打开一个步骤：[onFinish] 在结算页点「下一步」时调用，参数是这一关算不算过
/// （首次答对至少拿 1 星才算过；走到结算但全错＝没过）。
typedef LessonChallengeOpener = void Function(
  LessonSpec lesson,
  LessonStepKind kind,
  String filteredSource,
  void Function(bool passed) onFinish,
);

/// 一个单元的题目数据目录：每种步骤的全文与覆盖的知识点。
class LessonCatalog {
  LessonCatalog._(this.unitNo, this._sources, this._kps);

  final int unitNo;
  final Map<LessonStepKind, String> _sources;
  final Map<LessonStepKind, Set<String>> _kps;

  static Future<LessonCatalog> load(int unitNo, LessonSourceReader read) async {
    final sources = <LessonStepKind, String>{};
    final kps = <LessonStepKind, Set<String>>{};
    // 各步骤的数据并行读取；某类数据读不到只隐藏该步骤，不影响其他步骤。
    Future<String?> safeRead(LessonStepKind kind) async {
      try {
        return await read(unitNo, kind);
      } catch (_) {
        return null;
      }
    }

    final raws = await Future.wait([
      for (final kind in LessonStepKind.values) safeRead(kind),
    ]);
    for (final (i, kind) in LessonStepKind.values.indexed) {
      final raw = raws[i];
      if (raw == null) continue;
      try {
        final s = summarizeItems(raw);
        if (s.count == 0) continue;
        sources[kind] = raw;
        kps[kind] = s.kps;
      } catch (_) {
        continue;
      }
    }
    return LessonCatalog._(unitNo, sources, kps);
  }

  /// 有基础练习题的知识点；星级以它为准。
  Set<String> get kpsWithItems => _kps[LessonStepKind.observe] ?? const {};

  /// 本课有题的步骤，按枚举顺序。
  List<LessonStepKind> stepsOf(LessonSpec lesson) => [
    for (final k in LessonStepKind.values)
      if (_kps[k]?.intersection(lesson.kpIds).isNotEmpty ?? false) k,
  ];

  /// 本课某步骤的筛选后数据。
  String filtered(LessonSpec lesson, LessonStepKind kind) =>
      filterItemsByKnowledgePoints(_sources[kind]!, lesson.kpIds);

  /// 本课某步骤的题数（给课页副标题写「约 N 题」）。
  int countOf(LessonSpec lesson, LessonStepKind kind) {
    try {
      return summarizeItems(filtered(lesson, kind)).count;
    } catch (_) {
      return 0;
    }
  }

  /// 「闯」用的题：同一课同一步骤的题，但不是练习那一盘——题多时从练习那一组之后接着出，
  /// 题不够多时倒过来出，至少不再一模一样（MA-192）。
  String challenge(LessonSpec lesson, LessonStepKind kind) =>
      rotateForChallenge(filtered(lesson, kind));
}

/// 把题目数据里的 items 换到「练习之后的那一组」在前；读不懂的数据原样返回。
String rotateForChallenge(String source) {
  try {
    final d = jsonDecode(source);
    if (d is! Map<String, dynamic> || d['items'] is! List) return source;
    final items = List<dynamic>.of(d['items'] as List);
    if (items.length < 2) return source;
    final g = d['groupSize'] is int ? d['groupSize'] as int : 5;
    final rotated = items.length > g
        ? [...items.sublist(g), ...items.sublist(0, g)]
        : items.reversed.toList();
    return jsonEncode({...d, 'items': rotated});
  } catch (_) {
    return source;
  }
}

/// 课行星星：只画 2 颗，2 颗就是本课满星；3★ 暂未启用，页面上不提（总监 12-30 裁定）。
String starText(int stars) {
  final s = stars.clamp(0, 2);
  return '★' * s + '☆' * (2 - s);
}

/// 课卡上的星：这一课最好的一次得星，0～3（与结算页同一口径）。
String starText3(int stars) {
  final s = stars.clamp(0, 3);
  return '★' * s + '☆' * (3 - s);
}

/// 单元页：课列表。
class LessonListPage extends StatefulWidget {
  const LessonListPage({
    super.key,
    required this.unitNo,
    required this.read,
    required this.awardedKeys,
    required this.openStep,
    this.openChallengeStep,
    this.openChallenge,
    this.onSettled,
    this.unlockAll = mathUnlockAll,
    this.readLearn,
    this.learned,
    this.onLearned,
    this.wrongIds,
    this.onRecycle,
    this.storyFilm,
    this.storyBackendFactory,
    this.initialLesson,
    this.openExam,
  });

  /// 首页「继续学」直达：单元页一加载完就打开这一课（课序号，从 1 起）；找不到这一课就停在课列表。
  final int? initialLesson;

  /// 单元测试入口（MA-201）：为空或本单元未开放时不显示卡片。
  final void Function(MathExamLaunch launch)? openExam;

  /// 本单元故事片（MA-53）；为空不显示「看故事」卡片。
  final StoryFilm? storyFilm;

  /// 播放后端工厂；为空用 video_player（测试注入假后端）。
  final StoryFilmBackendFactory? storyBackendFactory;

  final Set<String> Function(LessonSpec lesson)? wrongIds;
  final void Function(LessonSpec lesson, String observeSource)? onRecycle;

  final int unitNo;
  final LessonSourceReader read;

  /// 读取本单元学习数据全文（MA-46-b）；为空或读取失败时课页不显示「学」。
  final Future<String?> Function(int unitNo)? readLearn;

  /// 已学完的 lessonId（每次重绘重新读取）与学完回调。
  final Set<String> Function()? learned;
  final void Function(String lessonId)? onLearned;

  /// 经验账本已发放的「知识点|级别」键；每次重绘时重新读取，做完一课回来星级即刷新。
  final Set<String> Function() awardedKeys;
  final LessonStepOpener openStep;

  /// 从「闯」进入的关；为空用 [openStep]。
  final LessonStepOpener? openChallengeStep;
  final LessonChallengeOpener? openChallenge;

  /// 闯关地图全部通过时回调（记「闯」灯事实）。
  final void Function(LessonSpec lesson, {required bool dare})? onSettled;
  final bool unlockAll;

  @override
  State<LessonListPage> createState() => _LessonListPageState();
}

class _LessonListPageState extends State<LessonListPage> {
  late final Future<LessonCatalog> _catalog = LessonCatalog.load(
    widget.unitNo,
    widget.read,
  );

  Map<String, LearnLesson> _learn = const {};

  @override
  void initState() {
    super.initState();
    // 当前学习位置（反馈入口据此补单元、课）。
    LearningLocation.enterUnit('math', '${widget.unitNo}');
    _loadLearn().then((_) => _openInitialLesson());
  }

  Future<void> _openInitialLesson() async {
    final n = widget.initialLesson;
    if (n == null) return;
    try {
      final catalog = await _catalog;
      if (!mounted) return;
      final lesson = lessonsOfUnit(widget.unitNo)
          .where((l) => l.lessonNo == n)
          .firstOrNull;
      if (lesson != null) _openLesson(catalog, lesson);
    } catch (_) {
      // 读不到就停在课列表。
    }
  }

  Future<void> _loadLearn() async {
    try {
      final raw = await widget.readLearn?.call(widget.unitNo);
      if (raw == null || !mounted) return;
      setState(() => _learn = parseLearnUnit(raw));
    } catch (_) {
      // 学习数据读不到只隐藏「学」，练习不受影响。
    }
  }

  void _openAlbum() {
    final done = widget.learned?.call() ?? const <String>{};
    final cards = [
      for (final l in lessonsOfUnit(widget.unitNo))
        if (done.contains(learnLessonId(l)) && _learn[learnLessonId(l)] != null)
          (
            title: '第 ${l.lessonNo} 课 ${l.name}',
            points: _learn[learnLessonId(l)]!.keyPoints,
          ),
    ];
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => KnowledgeAlbumPage(cards: cards)));
  }

  // 看故事：点卡片才打开播放页（不自动播放）。看完或加载失败进第一课；跳过回到单元页。
  void _openStory(LessonCatalog catalog, StoryFilm film) {
    final first = lessonsOfUnit(widget.unitNo)
        .where((l) => catalog.stepsOf(l).isNotEmpty)
        .firstOrNull;
    void goLesson() {
      if (!mounted) return;
      Navigator.of(context).pop();
      if (first != null) _openLesson(catalog, first);
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MathStoryFilmPage(
          film: film,
          unitNo: widget.unitNo,
          backendFactory: widget.storyBackendFactory,
          onFinishedGoLesson: goLesson,
          onFallback: goLesson,
          onSkip: () {
            if (mounted) Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  void _openLesson(
    LessonCatalog catalog,
    LessonSpec lesson, {
    bool replace = false,
  }) {
    // 下一课：本单元里排在后面、有题的第一课；学练闯三灯都亮后课页显示入口。
    final next = lessonsOfUnit(widget.unitNo)
        .where(
          (l) => l.lessonNo > lesson.lessonNo && catalog.stepsOf(l).isNotEmpty,
        )
        .firstOrNull;
    final route = MaterialPageRoute<void>(
      builder: (_) => LessonStepsPage(
        lesson: lesson,
        catalog: catalog,
        nextLesson: next,
        onNextLesson: next == null
            ? null
            : () => _openLesson(catalog, next, replace: true),
        openStep: widget.openStep,
        openChallengeStep: widget.openChallengeStep,
        openChallenge: widget.openChallenge,
        onSettled: widget.onSettled,
        starsOf: () => lessonStars(
          lesson,
          widget.awardedKeys(),
          kpsWithItems: catalog.kpsWithItems,
        ),
        learn: _learn[learnLessonId(lesson)],
        learned: widget.learned,
        onLearned: widget.onLearned,
        unlockAll: widget.unlockAll,
        wrongIds: widget.wrongIds == null
            ? null
            : () => widget.wrongIds!(lesson),
        onRecycle: widget.onRecycle,
      ),
    );
    final nav = Navigator.of(context);
    // 从「下一课」进来时替换当前课页，返回仍回到单元页。
    (replace ? nav.pushReplacement(route) : nav.push(route)).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LessonCatalog>(
      future: _catalog,
      builder: (context, snap) {
        if (snap.hasError) {
          return const LxEmptyState(
            message: '题目数据读取失败，退出再进来试试',
            illustration: Mascot(MascotPose.lost, size: 160),
          );
        }
        final catalog = snap.data;
        if (catalog == null) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                _SkeletonBlock(),
                SizedBox(height: 10),
                _SkeletonBlock(),
              ],
            ),
          );
        }
        final awarded = widget.awardedKeys();
        int starsOf(LessonSpec l) =>
            lessonStars(l, awarded, kpsWithItems: catalog.kpsWithItems);
        final lessons = [
          for (final lesson in lessonsOfUnit(widget.unitNo))
            if (catalog.stepsOf(lesson).isNotEmpty) lesson,
        ];
        final story = widget.storyFilm == null
            ? null
            : Padding(
                key: const Key('story-film-card'),
                padding: const EdgeInsets.only(bottom: 12),
                child: StoryFilmCard(
                  film: widget.storyFilm,
                  fallbackCover: SceneAssets.unit(
                    'math',
                    widget.unitNo,
                    alignment: const Alignment(0.7, 0),
                  ),
                  onOpen: () => _openStory(catalog, widget.storyFilm!),
                ),
              );
        final album = _learn.isEmpty
            ? null
            : MathEntryCard(
                key: const Key('knowledge-album'),
                leading: Icons.collections_bookmark,
                title: '知识卡册',
                subtitle: '每学完一课收一张本课要点卡',
                onTap: _openAlbum,
              );
        final tiles = [
          for (final lesson in lessons)
            _tile(catalog, lesson, starsOf, awarded),
          if (widget.openExam != null && mathExamUnits.contains(widget.unitNo))
            _examCard(catalog, starsOf),
        ];
        return LayoutBuilder(
          builder: (context, box) {
            final banner = _unitBanner(catalog, lessons, awarded);
            return UnitPageLayout(
              listKey: Key('lesson-list-${widget.unitNo}'),
              banner: banner,
              tiles: tiles,
              story: story,
              album: album,
            );
          },
        );
      },
    );
  }

  /// 单元横幅：本单元场景图 + 单元名 +「已完成 N / M 课」（完成＝学完且练到 1★，与数学首页同口径）。
  Widget _unitBanner(
    LessonCatalog catalog,
    List<LessonSpec> lessons,
    Set<String> awarded,
  ) {
    final learned = widget.learned?.call() ?? const <String>{};
    final done = [
      for (final l in lessons)
        if (lessonCompleted(
          l,
          learned: learned.contains(learnLessonId(l)),
          awarded: awarded,
          kpsWithItems: catalog.kpsWithItems,
        ))
          l,
    ].length;
    // 横幅比图扁得多：靠下、靠右取景，让船、摊位这些主体露出来，天空只留一点。
    final bg = SceneAssets.unit('math', widget.unitNo,
        alignment: const Alignment(0.75, 0.9));
    const ink = Color(0xFF0F3D2E);
    final spec = mathUnitManifest.where((u) => u.unitNo == widget.unitNo);
    return SceneBanner(
      key: const Key('unit-banner'),
      minHeight: 190,
      colors: LxColors.gradientOf('math'),
      title: spec.isEmpty
          ? mathUnitLabel(widget.unitNo)
          : spec.first.displayTitle,
      subtitle: '已完成 $done / ${lessons.length} 课',
      titleKey: const Key('unit-banner-title'),
      background: bg,
      textBackdrop: bg == null ? null : const Color(0xCCFFFFFF),
      titleColor: bg == null ? Colors.white : ink,
      subtitleColor: bg == null ? Colors.white : ink,
      character:
          SceneAssets.character('shishi_pencil') ??
          const Mascot(MascotPose.cheer, size: 120),
      characterSize: 120,
    );
  }

  // MA-201：单元测试入口。没学完也可以进（先试试），提示还差几课。
  Widget _examCard(LessonCatalog catalog, int Function(LessonSpec) starsOf) {
    final readiness = mathUnitExamReadiness(
      widget.unitNo,
      starsOf,
      unlockAll: widget.unlockAll,
      hasItems: (l) => catalog.stepsOf(l).isNotEmpty,
    );
    return MathEntryCard(
      key: Key('math-unit-exam-${widget.unitNo}'),
      leading: Icons.edit_note,
      title: '单元测试',
      subtitle: readiness.ready
          ? '这个单元都学会啦，来考一考，看看得多少分'
          : '还有 ${readiness.remainingLessons} 课没到 2★，先学更稳；也可以先试试',
      onTap: () => widget.openExam!(
        MathExamLaunch(
          unitNo: widget.unitNo,
          readiness: readiness,
          openLesson: (lessonId) {
            for (final l in lessonsOfUnit(widget.unitNo)) {
              if (learnLessonId(l) == lessonId) {
                _openLesson(catalog, l);
                return;
              }
            }
          },
        ),
      ),
    );
  }

  Widget _tile(
    LessonCatalog catalog,
    LessonSpec lesson,
    int Function(LessonSpec) starsOf,
    Set<String> awarded,
  ) {
    final open = isLessonUnlocked(lesson, starsOf, unlockAll: widget.unlockAll);
    final stars = starsOf(lesson);
    return MathEntryCard(
      key: Key('math-lesson-${lesson.unitNo}-${lesson.lessonNo}'),
      locked: !open,
      sceneLesson: (lesson.unitNo, lesson.lessonNo),
      leading: open ? Icons.menu_book : Icons.lock,
      title: '第 ${lesson.lessonNo} 课 ${lesson.name}',
      subtitle: open
          ? lessonOneLiner(lesson, _learn[learnLessonId(lesson)])
          : '先拿到上一课的 1★ 再来',
      trailing: open
          ? starText3(
              lessonBestStars(
                lesson,
                widget.learned?.call() ?? const <String>{},
                cumulative: stars,
              ),
            )
          : null,
      trailingKey: Key('lesson-stars-${lesson.unitNo}-${lesson.lessonNo}'),
      bottom: Builder(
        builder: (_) {
          final lamps = lessonLampState(
            lesson,
            stars,
            widget.learned?.call() ?? const <String>{},
          );
          return LessonLamps(
            key: Key('lesson-lamps-${lesson.unitNo}-${lesson.lessonNo}'),
            learned: lamps.learn,
            practiced: lamps.practice,
            challenged: lamps.dare,
          );
        },
      ),
      onTap: () {
        if (!open) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            mathToast(
              '先拿到上一课的 1★，这一课就开放啦。',
              key: const Key('lesson-locked-toast'),
            ),
          );
          return;
        }
        _openLesson(catalog, lesson);
      },
    );
  }
}

/// 加载中的静态骨架灰块（不闪烁、无计时器）。
class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock();

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('lesson-skeleton'),
    height: 80,
    decoration: BoxDecoration(
      color: LxColors.tileEdge,
      borderRadius: BorderRadius.circular(LxTheme.cardRadius),
    ),
  );
}

/// 「练」「闯」灯的事实键（MA-187）：基础练习、应用挑战（或闯关地图）结算后写入，和「学」同存。
String practiceDoneId(LessonSpec l) => '${learnLessonId(l)}#practice';

/// 这一课最好的一次得星（0～3，与结算页同一口径 settlementStars）：事实键 `<课>#best<星>`。
/// 老用户没有这类键：用本课累计掌握级别（lessonStars，1～2）垫底，所以星数只增不减。
String bestStarsDoneId(LessonSpec l, int stars) => '${learnLessonId(l)}#best$stars';

int lessonBestStars(
  LessonSpec lesson,
  Set<String> done, {
  required int cumulative,
}) {
  var best = cumulative.clamp(0, 3);
  for (var s = 3; s > best; s--) {
    if (done.contains(bestStarsDoneId(lesson, s))) {
      best = s;
      break;
    }
  }
  return best;
}
String dareDoneId(LessonSpec l) => '${learnLessonId(l)}#dare';

/// 操作玩法（主练习等）结算后记的事实键（MA-191）：课页该行打 ✓，刷新后仍在。
String stepDoneId(LessonSpec l, LessonStepKind kind) =>
    '${learnLessonId(l)}#step-${kind.name}';

/// 本课三盏灯：走共享统一判定（S-81-b）。练＝星≥1 或练习已结算；闯＝星≥2 或应用挑战/闯关已结算。
LessonLampState lessonLampState(
  LessonSpec lesson,
  int stars,
  Set<String> done,
) => judgeLessonLamps(
  LessonLampFacts(
    learned: done.contains(learnLessonId(lesson)),
    practiced: stars >= 1 || done.contains(practiceDoneId(lesson)),
    dared: stars >= 2 || done.contains(dareDoneId(lesson)),
  ),
);

/// 这一课学什么的一句话：优先用目录里的学习目标，没有就取「方法小结」屏的那句，再退到第一条要点。
String? lessonOneLiner(LessonSpec l, LearnLesson? learn) {
  final g = lessonGoal(l.unitNo, l.lessonNo);
  if (g != null && g.isNotEmpty) return g;
  if (learn == null) return null;
  for (final sc in learn.screens) {
    if (sc.type == 'method' && sc.text.trim().isNotEmpty) return sc.text.trim();
  }
  final kp = learn.keyPoints;
  return kp.isEmpty ? null : kp.first;
}

/// 整册学完（MA-300）：本册每一课的灯（学、练、闯）都亮。没有可亮的灯的课不拦。
/// [lessons] 默认全册；[starsOf] 取课的星级；[done] 是已学/练/闯完成的事实键集合。
/// 首页用它决定是否显示「本册学完啦」。
bool isVolumeDone({
  Iterable<LessonSpec>? lessons,
  required int Function(LessonSpec) starsOf,
  required Set<String> done,
}) {
  final all = (lessons ?? mathLessonManifest).toList();
  if (all.isEmpty) return false;
  for (final l in all) {
    final lamps = lessonLampState(l, starsOf(l), done);
    if (lamps.applicableCount > 0 && !lamps.allDone) return false;
  }
  return true;
}

/// 学习数据里的课编号，对齐 [LessonSpec]：`<目录 kpPrefix>.uNN.lNN`。
String learnLessonId(LessonSpec l) {
  final u = l.unitNo.toString().padLeft(2, '0');
  final n = l.lessonNo.toString().padLeft(2, '0');
  return '${l.kpPrefix}.u$u.l$n';
}

/// 课页：第一步是「学」，学完后开放该课的掌握步骤按钮（有题才显示）。
class LessonStepsPage extends StatefulWidget {
  const LessonStepsPage({
    super.key,
    required this.lesson,
    required this.catalog,
    required this.openStep,
    this.openChallengeStep,
    this.openChallenge,
    this.onSettled,
    this.starsOf,
    this.learn,
    this.learned,
    this.onLearned,
    this.unlockAll = false,
    this.wrongIds,
    this.onRecycle,
    this.nextLesson,
    this.onNextLesson,
  });

  /// 本单元里的下一课；学练闯三灯都亮后课页底部给「下一课」入口。
  final LessonSpec? nextLesson;
  final VoidCallback? onNextLesson;

  /// 本课仍答错的题号与打开「错题回收」小关（MA-46-e）；无错题时不显示入口。
  final Set<String> Function()? wrongIds;
  final void Function(LessonSpec lesson, String observeSource)? onRecycle;

  final LessonSpec lesson;
  final LessonCatalog catalog;
  final LessonStepOpener openStep;
  final LessonStepOpener? openChallengeStep;
  final LessonChallengeOpener? openChallenge;
  final void Function(LessonSpec lesson, {required bool dare})? onSettled;

  /// 本课当前星级（MA-189：行上的 ✓ 与单元页灯走同一判定 [lessonLampState]）；为空按 0★。
  final int Function()? starsOf;

  /// 本课学习数据；为空表示没有，课页不显示「学」也不拦练习。
  final LearnLesson? learn;
  final Set<String> Function()? learned;
  final void Function(String lessonId)? onLearned;

  /// LELEXUE_UNLOCK_ALL：不拦练习，「学」仍排第一。
  final bool unlockAll;

  @override
  State<LessonStepsPage> createState() => _LessonStepsPageState();
}

bool _isChoiceStep(LessonStepKind k) =>
    k == LessonStepKind.observe || k == LessonStepKind.apply;

/// 本课目录声明的操作玩法（R8）；没声明、名称不认识或本课没有这步数据时返回 null。
LessonStepKind? mainGameKind(LessonSpec lesson, List<LessonStepKind> steps) {
  final name = lesson.mainGame;
  if (name == null) return null;
  for (final k in steps) {
    if (k.name == name && !_isChoiceStep(k)) return k;
  }
  return null;
}

/// R8：有操作玩法的课，主玩法排第一，其余操作玩法随后，选择题（基础练习、应用挑战）降到最后；
/// 没有的课保持原顺序。只改顺序，不删任何步骤，知识点覆盖不变。
List<LessonStepKind> orderStepsForLesson(
  LessonSpec lesson,
  List<LessonStepKind> steps,
) {
  final main = mainGameKind(lesson, steps);
  if (main == null) return steps;
  return [
    main,
    for (final k in steps)
      if (k != main && !_isChoiceStep(k)) k,
    for (final k in steps)
      if (_isChoiceStep(k)) k,
  ];
}

/// 「闯」地图上的关：本课全部操作玩法（最多 [kMaxChallengeStages] 关，不静默截断声明过的玩法）；
/// 没有操作玩法时闯＝应用挑战，没有应用挑战就用全部步骤。
const int kMaxChallengeStages = 6;

List<LessonStepKind> challengeKindsOf(List<LessonStepKind> steps) {
  final ops = steps.where((k) => !_isChoiceStep(k)).toList();
  // 没有操作玩法时闯＝应用挑战（不再把基础练习同一套题当闯）。
  final choice = steps.contains(LessonStepKind.apply)
      ? [LessonStepKind.apply]
      : steps;
  return (ops.isEmpty ? choice : ops).take(kMaxChallengeStages).toList();
}

class _LessonStepsPageState extends State<LessonStepsPage> {
  @override
  void initState() {
    super.initState();
    LearningLocation.enterLesson(
      'math',
      '${widget.lesson.unitNo}',
      '${widget.lesson.lessonNo}',
    );
  }

  LessonLampState get _lamps => lessonLampState(
    widget.lesson,
    widget.starsOf?.call() ?? 0,
    widget.learned?.call() ?? const <String>{},
  );

  // 课内玩法页顶部「学练闯」胶囊的登记（共用 LessonPhaseTabs）：
  // 没有学习数据的课，「学」不存在，练习不拦。
  LessonPhaseNav? _nav;

  LessonLampState _navStates() {
    final l = widget.lesson;
    final done = widget.learned?.call() ?? const <String>{};
    final stars = widget.starsOf?.call() ?? 0;
    return judgeLessonLamps(
      LessonLampFacts(
        learned: done.contains(learnLessonId(l)),
        practiced: stars >= 1 || done.contains(practiceDoneId(l)),
        dared: stars >= 2 || done.contains(dareDoneId(l)),
        hasLearn: widget.learn != null,
      ),
    );
  }

  void _navOpen(LessonLampSlot slot) {
    if (!mounted) return;
    final lesson = widget.lesson;
    final steps = orderStepsForLesson(lesson, widget.catalog.stepsOf(lesson));
    switch (slot) {
      case LessonLampSlot.learn:
        if (widget.learn != null) _openLearn();
      case LessonLampSlot.practice:
        if (steps.isNotEmpty) {
          _openStepFlow(
            lesson,
            steps,
            mainGameKind(lesson, steps) ?? steps.first,
          );
        }
      case LessonLampSlot.dare:
        if (steps.isNotEmpty) _openChallenge(lesson, steps);
    }
  }

  // 结算后先交给上层记事实，再重建本页，行上的 ✓ 当场出现（刷新后由持久化的事实还原）。
  void _onSettled(LessonSpec lesson, {required bool dare}) {
    widget.onSettled?.call(lesson, dare: dare);
    if (mounted) setState(() {});
  }

  Animation<double>? _covered;

  // 上面的练习页盖住又退出后重建本页，操作玩法行上的 ✓ 当场出现（MA-191）。
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_nav == null) {
      _nav = LessonPhaseNav(
        states: _navStates,
        open: _navOpen,
        unlockAll: widget.unlockAll,
        route: ModalRoute.of(context),
      );
      LessonPhaseNav.install(_nav!);
    }
    final a = ModalRoute.of(context)?.secondaryAnimation;
    if (identical(a, _covered)) return;
    _covered?.removeStatusListener(_onCoverStatus);
    _covered = a?..addStatusListener(_onCoverStatus);
  }

  void _onCoverStatus(AnimationStatus st) {
    if (st == AnimationStatus.dismissed && mounted) setState(() {});
  }

  @override
  void dispose() {
    if (_nav != null) LessonPhaseNav.remove(_nav!);
    _covered?.removeStatusListener(_onCoverStatus);
    super.dispose();
  }

  // 操作玩法（非「观察/应用」两个选择步骤）结算后打 ✓（MA-191）。
  bool _stepDone(LessonSpec lesson, LessonStepKind kind) =>
      kind != LessonStepKind.observe &&
      kind != LessonStepKind.apply &&
      (widget.learned?.call().contains(stepDoneId(lesson, kind)) ?? false);

  bool get _isLearned =>
      widget.learned?.call().contains(learnLessonId(widget.lesson)) ?? false;

  void _openLearn() {
    final learn = widget.learn!;
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => LearnPage(
              title: widget.lesson.name,
              lesson: learn,
              goal: lessonGoal(widget.lesson.unitNo, widget.lesson.lessonNo),
              unitNo: widget.lesson.unitNo,
              lessonNo: widget.lesson.lessonNo,
              onLearned: () =>
                  widget.onLearned?.call(learnLessonId(widget.lesson)),
            ),
          ),
        )
        .then((_) {
          if (mounted) setState(() {});
        });
  }

  // 打开 [kind]，并把「下一步」接到本课列表里的下一个练习；最后一个为 null。
  void _openStepFlow(
    LessonSpec lesson,
    List<LessonStepKind> steps,
    LessonStepKind kind,
  ) {
    final i = steps.indexOf(kind);
    final next = i >= 0 && i + 1 < steps.length ? steps[i + 1] : null;
    LessonStepHint.nextName = next?.shortLabel;
    widget.openStep(
      lesson,
      kind,
      widget.catalog.filtered(lesson, kind),
      next == null ? null : () => _openStepFlow(lesson, steps, next),
    );
  }

  // 「闯」：本课操作玩法串成一张地图（没有操作玩法时用全部步骤），做完一关回到地图。
  void _openChallenge(LessonSpec lesson, List<LessonStepKind> steps) {
    final kinds = challengeKindsOf(steps);
    final stages = [
      for (final k in kinds)
        MapStage(
          id: k.name,
          sourcePage: PlayKind.choice,
          knowledgePointId: lesson.kpIds.isEmpty ? '' : lesson.kpIds.first,
          itemFrom: 0,
          itemTo: 0,
        ),
    ];
    void startStage(MapStage stage, void Function(bool passed) onDone) {
      final kind = kinds.firstWhere((k) => k.name == stage.id);
      final src = widget.catalog.challenge(lesson, kind);
      final open = widget.openChallenge;
      if (open != null) {
        open(lesson, kind, src, onDone);
        return;
      }
      (widget.openChallengeStep ?? widget.openStep)(
        lesson,
        kind,
        src,
        () => onDone(true),
      );
    }

    // 只有一关时不再绕「地图→简介→开始」：点「闯」直接开始这一关，做完回到本课页。
    if (stages.length == 1) {
      startStage(stages.first, (passed) {
        if (passed) _onSettled(lesson, dare: true);
      });
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FinalMapPage(
          title: '第 ${lesson.lessonNo} 课 闯一闯',
          bannerText: '第 ${lesson.lessonNo} 课 闯一闯：${lesson.name}',
          scene:
              SceneAssets.lesson('math', lesson.unitNo, lesson.lessonNo) ??
              SceneAssets.unit(
                'math',
                lesson.unitNo,
                alignment: const Alignment(0.7, 0),
              ),
          stageTitle: (stage) =>
              kinds.firstWhere((k) => k.name == stage.id).label,
          doneText: '这一课的闯关都通过啦！回到课页，看看下一课吧。',
          stages: stages,
          onVolumeDone: () => _onSettled(lesson, dare: true),
          stageBuilder: (ctx, stage, onDone) {
            final kind = kinds.firstWhere((k) => k.name == stage.id);
            return Scaffold(
              appBar: mathAppBar(kind.label),
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        kind.label,
                        key: const Key('challenge-stage-name'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '做完这一关，就回到闯关地图。答错了会有讲解，不扣分。',
                        key: Key('challenge-stage-hint'),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 24),
                      LxButton.primary(
                        key: Key('challenge-start-${kind.name}'),
                        label: '开始这一关',
                        expand: false,
                        onPressed: () => startStage(stage, onDone),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// 本课情景图（整张显示、不裁人物；没有登记就用本单元场景图）。
  Widget _lessonArt(LessonSpec lesson) => LessonStepsLayout.artImage(
    'math',
    SceneAssets.lesson('math', lesson.unitNo, lesson.lessonNo, fit: BoxFit.fill) ??
        SceneAssets.unit(
          'math',
          lesson.unitNo,
          alignment: const Alignment(0.7, 0.5),
        ),
    key: const Key('lesson-art'),
  );

  /// 步骤副标题：写清这一步练什么、大约几题。
  String? _stepHint(
    LessonSpec lesson,
    LessonStepKind kind,
    LessonStepKind? mainKind,
    bool hasLearn,
  ) {
    final n = widget.catalog.countOf(lesson, kind);
    final cnt = n > 0 ? '约 $n 题' : null;
    switch (kind) {
      case LessonStepKind.observe:
        return ['基础题，把本课的点练熟，答对拿 1★', ?cnt].join('，');
      case LessonStepKind.apply:
        return ['应用题，把本课的点用到生活里，答对拿 2★', ?cnt].join('，');
      default:
        return kind == mainKind
            ? '动手玩一玩，把这一课的点玩明白'
            : (hasLearn ? '想不起来？点上面的「学」再看一遍' : null);
    }
  }

  /// 课名、第几课、本课目标。
  Widget _lessonHeading(LessonSpec lesson) => LessonStepsLayout.headingText(
    key: const Key('lesson-heading'),
    ordinalKey: const Key('lesson-banner-title'),
    ordinal: '第 ${lesson.lessonNo} 课',
    title: lesson.name,
    goal: lessonOneLiner(lesson, widget.learn),
  );

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final steps = orderStepsForLesson(lesson, widget.catalog.stepsOf(lesson));
    final mainKind = mainGameKind(lesson, steps);
    final hasLearn = widget.learn != null;
    final practiceOpen = !hasLearn || _isLearned || widget.unlockAll;
    return Scaffold(
      appBar: mathAppBar(
        '${mathUnitLabel(lesson.unitNo)} · 第 ${lesson.lessonNo} 课',
        actions: [
          MathFeedback.forGame(
            gameId: 'lesson-steps',
            unit: lesson.unitNo,
            lesson: lesson.lessonNo,
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, box) {
          final cards = <Widget>[
            if (hasLearn)
              MathEntryCard(
                key: const Key('lesson-step-learn'),
                leading: Icons.lightbulb_outline,
                title: '学',
                subtitle: _isLearned ? '已学完，随时可以重看' : '先看视视的问题，再动手试一试',
                trailing: _isLearned ? '✓' : null,
                onTap: _openLearn,
              ),
            if (practiceOpen &&
                widget.onRecycle != null &&
                (widget.wrongIds?.call().isNotEmpty ?? false) &&
                steps.contains(LessonStepKind.observe))
              MathEntryCard(
                key: const Key('lesson-step-recycle'),
                leading: Icons.replay,
                title: '错题回收小关',
                subtitle: '把之前没答对的题再试一试，不扣分',
                onTap: () => widget.onRecycle!(
                  lesson,
                  widget.catalog.filtered(lesson, LessonStepKind.observe),
                ),
              ),
            for (final kind in steps)
              MathEntryCard(
                key: Key('lesson-step-${kind.name}'),
                locked: !practiceOpen,
                leading: practiceOpen
                    ? Icons.play_circle_outline
                    : Icons.lock_outline,
                title: kind.label,
                trailing: kind == LessonStepKind.observe &&
                        (_lamps.practice || _lamps.dare)
                    ? '✓'
                    : kind == LessonStepKind.apply && _lamps.dare
                    ? '✓'
                    : _stepDone(lesson, kind)
                    ? '✓'
                    : null,
                subtitle: practiceOpen
                    ? _stepHint(lesson, kind, mainKind, hasLearn)
                    : '学完这一课再来练',
                onTap: () {
                  if (!practiceOpen) {
                    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                      mathToast(
                        '先学一学这一课，练习就开放啦。',
                        key: const Key('learn-first-toast'),
                      ),
                    );
                    return;
                  }
                  _openStepFlow(lesson, steps, kind);
                },
              ),
            if (steps.isNotEmpty)
              MathEntryCard(
                key: const Key('lesson-step-challenge'),
                locked: !practiceOpen,
                leading: practiceOpen
                    ? Icons.flag_outlined
                    : Icons.lock_outline,
                title: '闯',
                trailing: _lamps.dare ? '✓' : null,
                subtitle: practiceOpen
                    ? (steps.any((k) => !_isChoiceStep(k))
                          ? '把这一课的玩法连起来闯一闯'
                          : '和上面的「应用挑战」是同一关，做完一起打勾')
                    : '学完这一课再来闯',
                onTap: () {
                  if (!practiceOpen) {
                    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                      mathToast(
                        '先学一学这一课，闯关就开放啦。',
                        key: const Key('learn-first-toast'),
                      ),
                    );
                    return;
                  }
                  _openChallenge(lesson, steps);
                },
              ),
            if (widget.nextLesson != null &&
                widget.onNextLesson != null &&
                _lamps.allDone)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: LxButton.primary(
                  key: const Key('lesson-next'),
                  label:
                      '下一课：第 ${widget.nextLesson!.lessonNo} 课 ${widget.nextLesson!.name}',
                  onPressed: widget.onNextLesson,
                ),
              ),
          ];
          return LessonStepsLayout(
            art: _lessonArt(lesson),
            heading: _lessonHeading(lesson),
            steps: cards,
          );
        },
      ),
    );
  }
}

/// 课站点的「学、练、闯」三盏灯（MA-46-e）：亮＝已完成。
/// 学＝学完本课；练＝练习达 1★；闯＝练习达 2★（挑战关样板上线前以 2★ 点亮）。
/// 灯用图标加文字区分，不只靠颜色，不闪烁（0043）。
class LessonLamps extends StatelessWidget {
  const LessonLamps({
    super.key,
    required this.learned,
    required this.practiced,
    required this.challenged,
    this.lampHints,
  });

  final bool learned;
  final bool practiced;
  final bool challenged;
  final List<String?>? lampHints;

  @override
  Widget build(BuildContext context) => LessonLampRow(
    learned: learned,
    practiced: practiced,
    challenged: challenged,
    lampHints: lampHints,
  );
}
