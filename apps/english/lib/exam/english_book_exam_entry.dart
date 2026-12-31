// 英语册首页的期中、期末测试入口（EN-T-760，决定 0096）。
// 开放条件与单元测试一致：范围内各课到 2★；没到也能点进入口页先试试。
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart' show UserId;
import 'package:shared/exam.dart';
import 'package:shared/progress/persistent_progress_storage.dart' show ProgressStorageHolder;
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

class EnglishBookExamEntry extends StatefulWidget {
  const EnglishBookExamEntry({super.key, required this.units, required this.onStudyLesson});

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
    final stars = <String, int>{};
    try {
      spec = await loadEnglishExamSpec(englishBundle.loadString);
      for (final e in widget.units) {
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

  ExamReadiness _readiness(ExamSpec spec, ExamScope scope) => LessonStarsGate(
        spec: spec,
        unlockAll: englishUnlockAll,
        // 没有这一课的记录（该课没有题）不挡开考。
        starsOf: (id) => _stars[id] ?? 2,
      ).readiness(scope);

  Future<void> _open(ExamSpec spec, ExamScope scope, String title) async {
    final nos = [
      for (final u in spec.unitsIn(scope)) int.parse(u.unitId.substring(1)),
    ];
    final bank = await loadEnglishExamBank(nos, englishBundle.loadString);
    if (!mounted) return;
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
          readiness: _readiness(spec, scope),
          sync: EnglishSession.examSyncOf(context, spec),
          onExit: () => Navigator.of(ctx).pop(),
          onStudyLesson: (lessonId) {
            Navigator.of(ctx).pop();
            final l = englishExamLessonOf(lessonId);
            if (l == null) return;
            final code = 'unit${l.unit}';
            final entry = widget.units.where((e) => e.code == code).firstOrNull;
            if (entry != null) widget.onStudyLesson(entry, l.lesson);
          },
        ),
      ),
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
        _card(spec, const ExamScope.midterm(), '期中测试', 'midterm', '第 1–3 单元一起考'),
        _card(spec, const ExamScope.final_(), '期末测试', 'final', '全册一起考'),
      ],
    );
  }

  Widget _card(ExamSpec spec, ExamScope scope, String title, String key, String range) {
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
            Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 18)),
            const SizedBox(height: 4),
            Text(r.ready ? '$range，来考一考' : '$range；还有 ${r.remainingLessons} 课没到 2★，先学更稳；也可以先试试'),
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
