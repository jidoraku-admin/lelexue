// 英语册首页的期中、期末测试入口（EN-T-760，决定 0096）。
// 开放条件与单元测试一致：范围内各课到 2★；没到也能点进入口页先试试。
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart' show SubjectCode, UserId;
import 'package:shared/exam.dart';
import 'package:shared/progress/persistent_progress_storage.dart'
    show ProgressStorageHolder;
import 'package:shared/widgets/widgets.dart';

import '../data/english_assets.dart';
import '../data/progress_store.dart';
import '../data/unit_index.dart';
import '../data/unit_repository.dart';
import '../domain/lesson_catalog.dart';
import '../domain/unlock_all.dart';
import '../ui/english_session.dart';
import 'english_exam_data.dart';
import 'english_exam_flow.dart';

/// 各课星级（按考试课号 u1-a 取），没有题的课记 2 星不挡开考。
Future<Map<String, int>> _loadLessonStars(
  ExamSpec spec,
  List<UnitIndexEntry> units,
) async {
  final stars = <String, int>{};
  for (final e in units) {
    final unitId = englishExamUnitId(e.code);
    if (unitId == null || !spec.units.any((u) => u.unitId == unitId)) continue;
    final unit = await const UnitRepository().load(e.assetPath);
    final progress = await ProgressStore(unitCode: unit.code).load();
    final no = int.parse(unitId.substring(1));
    for (final l in lessonsOf(unit)) {
      final id = 'u$no-${String.fromCharCode(0x60 + l.number)}';
      stars[id] = l.steps.isEmpty ? 2 : lessonStars(progress, l, unit: unit);
    }
  }
  return stars;
}

ExamReadiness _readinessOf(
  ExamSpec spec,
  ExamScope scope,
  Map<String, int> stars,
) => LessonStarsGate(
  spec: spec,
  unlockAll: englishUnlockAll,
  // 没有这一课的记录（该课没有题）不挡开考。
  starsOf: (id) => stars[id] ?? 2,
).readiness(scope);

/// 打开期中/期末考试流程（册首页的考试卡与「本册学完啦」卡共用）。
Future<void> _openBookExam(
  BuildContext context, {
  required List<UnitIndexEntry> units,
  required ExamSpec spec,
  required ExamScope scope,
  required String title,
  required Map<String, int> stars,
  required void Function(UnitIndexEntry unit, int lessonNo) onStudyLesson,
}) async {
  final nos = [
    for (final u in spec.unitsIn(scope)) int.parse(u.unitId.substring(1)),
  ];
  final bank = await loadEnglishExamBank(nos, englishBundle.loadString);
  if (!context.mounted) return;
  final userId = EnglishSession.identityOf(context).userId;
  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (ctx) => EnglishExamFlow(
        scope: scope,
        title: title,
        spec: spec,
        bank: bank,
        userId: UserId(userId ?? 'local'),
        storage: ProgressStorageHolder.current,
        readiness: _readinessOf(spec, scope, stars),
        sync: EnglishSession.examSyncOf(context, spec),
        onExit: () => Navigator.of(ctx).pop(),
        onStudyLesson: (lessonId) {
          Navigator.of(ctx).pop();
          final l = englishExamLessonOf(lessonId);
          if (l == null) return;
          final code = 'unit${l.unit}';
          final entry = units.where((e) => e.code == code).firstOrNull;
          if (entry != null) onStudyLesson(entry, l.lesson);
        },
      ),
    ),
  );
}

/// 首页/学科页上的「本册学完啦」卡（共用 [VolumeDoneCard]）：
/// 没考过期末 → 去期末考试；考过 → 显示成绩与「换题重考」。[done] 由调用方按「全册课都完成」传入。
class EnglishVolumeDoneCard extends StatefulWidget {
  const EnglishVolumeDoneCard({
    super.key,
    required this.units,
    required this.done,
    required this.onStudyLesson,
  });

  final List<UnitIndexEntry> units;
  final bool done;
  final void Function(UnitIndexEntry unit, int lessonNo) onStudyLesson;

  @override
  State<EnglishVolumeDoneCard> createState() => _EnglishVolumeDoneCardState();
}

class _EnglishVolumeDoneCardState extends State<EnglishVolumeDoneCard> {
  ExamSpec? _spec;
  Map<String, int> _stars = const {};
  int? _score;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final spec = await loadEnglishExamSpec(englishBundle.loadString);
      final stars = await _loadLessonStars(spec, widget.units);
      if (!mounted) return;
      final userId = EnglishSession.identityOf(context).userId;
      final h = await ExamHistoryStore(
        storage: ProgressStorageHolder.current,
        subject: SubjectCode.english,
        userId: UserId(userId ?? 'local'),
      ).load(const ExamScope.final_());
      if (!mounted) return;
      setState(() {
        _spec = spec;
        _stars = stars;
        _score = h.combinedScore ?? h.latest?.score;
      });
    } catch (_) {}
  }

  Future<void> _open() async {
    final spec = _spec;
    if (spec == null) return;
    await _openBookExam(
      context,
      units: widget.units,
      spec: spec,
      scope: const ExamScope.final_(),
      title: '期末测试',
      stars: _stars,
      onStudyLesson: widget.onStudyLesson,
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.done || _spec == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: VolumeDoneCard(
        subject: 'english',
        message: '本册学完啦！休息一下，看看远处吧。',
        examLabel: '去期末考试',
        onExam: _open,
        score: _score,
        scoreLabel: _score == null ? null : '期末考试 $_score 分',
        retakeLabel: '换题重考',
      ),
    );
  }
}

class EnglishBookExamEntry extends StatefulWidget {
  const EnglishBookExamEntry({
    super.key,
    required this.units,
    required this.onStudyLesson,
  });

  final List<UnitIndexEntry> units;

  /// 补学：按单元与课号打开对应学习页（考试页退出后调用）。
  final void Function(UnitIndexEntry unit, int lessonNo) onStudyLesson;

  @override
  State<EnglishBookExamEntry> createState() => _EnglishBookExamEntryState();
}

class _EnglishBookExamEntryState extends State<EnglishBookExamEntry> {
  ExamSpec? _spec;
  Map<String, int> _stars = const {};
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    ExamSpec? spec;
    var stars = <String, int>{};
    try {
      spec = await loadEnglishExamSpec(englishBundle.loadString);
      stars = await _loadLessonStars(spec, widget.units);
    } catch (_) {
      spec = null;
    }
    if (!mounted) return;
    setState(() {
      _spec = spec;
      _stars = stars;
      _loaded = true;
    });
  }

  ExamReadiness _readiness(ExamSpec spec, ExamScope scope) =>
      _readinessOf(spec, scope, _stars);

  Future<void> _open(ExamSpec spec, ExamScope scope, String title) async {
    await _openBookExam(
      context,
      units: widget.units,
      spec: spec,
      scope: scope,
      title: title,
      stars: _stars,
      onStudyLesson: widget.onStudyLesson,
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final spec = _spec;
    if (!_loaded || spec == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _card(
          spec,
          const ExamScope.midterm(),
          '期中测试',
          'midterm',
          '第 1–3 单元一起考',
        ),
        _card(spec, const ExamScope.final_(), '期末测试', 'final', '全册一起考'),
      ],
    );
  }

  Widget _card(
    ExamSpec spec,
    ExamScope scope,
    String title,
    String key,
    String range,
  ) {
    if (spec.unitsIn(scope).isEmpty) return const SizedBox.shrink();
    final r = _readiness(spec, scope);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LxCard(
        key: ValueKey<String>('english-$key-exam'),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 4),
            Text(
              r.ready
                  ? '$range，来考一考'
                  : '$range；还有 ${r.remainingLessons} 课没到 2★，先学更稳；也可以先试试',
            ),
            const SizedBox(height: 8),
            LxButton.secondary(
              key: ValueKey<String>('english-$key-exam-open'),
              label: '去测试',
              expand: false,
              onPressed: () => _open(spec, scope, title),
            ),
          ],
        ),
      ),
    );
  }
}
