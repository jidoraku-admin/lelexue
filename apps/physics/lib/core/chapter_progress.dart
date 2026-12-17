// 物理章节进度（全面自评 2026-12-13）：第一章 P1→P4 闯关与各章 Boss 通过记录。
// physics.md 第 3 节：章 Boss 通过后解锁下一章；第一章始终开放。
// 按 UserId 存在学科存储（0031 第 1 条）；共通持久存储（S-38）就绪前由入口传入进程内存储。
import 'dart:convert';

import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'catalog.dart';
import 'lessons.dart';
import 'slice_progress.dart';

/// 单元（章）数，来自目录。
int get physicsChapterCount => PhysicsCatalog.current.unitCount;

class ChapterProgress {
  const ChapterProgress({
    this.slices = const {},
    this.bosses = const {},
    Set<String> lessonSteps = const {},
    this.partial = const {},
    // ignore: prefer_initializing_formals
  }) : _lessonSteps = lessonSteps;

  /// 练习中途进度（随时可停不丢进度）：`chNN-lM:关卡id` → 已答题数；做完即清除。
  final Map<String, int> partial;

  ChapterProgress withPartial(String key, int answered) => ChapterProgress(
    slices: slices,
    bosses: bosses,
    lessonSteps: _lessonSteps,
    partial: {
      for (final e in partial.entries)
        if (e.key != key) e.key: e.value,
      if (answered > 0) key: answered,
    },
  );

  final Set<String> _lessonSteps;

  /// 已通过的课内步骤键（`chNN-lM:步骤`）。旧进度的 P1–P4 自动映射到第一章各课。
  Set<String> get lessonSteps => {
    ..._lessonSteps,
    for (final s in slices) lessonStepKey(1, sliceLesson[s.name]!, s.name),
  };

  /// 某课已通过的步骤数。
  int lessonStepCount(int chapter, int lesson) {
    final prefix = '${lessonKey(chapter, lesson)}:';
    return lessonSteps.where((k) => k.startsWith(prefix)).length;
  }

  ChapterProgress withLessonStep(int chapter, int lesson, String stepId) =>
      ChapterProgress(
        slices: slices,
        bosses: bosses,
        lessonSteps: {..._lessonSteps, lessonStepKey(chapter, lesson, stepId)},
        partial: {
          for (final e in partial.entries)
            if (e.key != lessonStepKey(chapter, lesson, stepId)) e.key: e.value,
        },
      );

  final Set<SliceLevel> slices;

  /// 已通过 Boss 的章号（1–6）。
  final Set<int> bosses;

  SliceProgress get slice => SliceProgress(slices);

  /// 单元解锁条件来自目录 `unlockAfter`（先通过所列单元的 Boss）。
  bool isChapterUnlocked(int chapter) =>
      PhysicsCatalog.current.unlockChapters(chapter).every(bosses.contains);

  ChapterProgress withSlice(SliceLevel l) => ChapterProgress(
    slices: {...slices, l},
    bosses: bosses,
    lessonSteps: _lessonSteps,
    partial: partial,
  );

  ChapterProgress withBoss(int chapter) => ChapterProgress(
    slices: slices,
    bosses: {...bosses, chapter},
    lessonSteps: _lessonSteps,
    partial: partial,
  );

  String toJson() => jsonEncode({
    'version': 1,
    'slices': [for (final s in slices) s.name]..sort(),
    'bosses': bosses.toList()..sort(),
    'lessonSteps': _lessonSteps.toList()..sort(),
    if (partial.isNotEmpty) 'partial': partial,
  });

  static ChapterProgress? tryParse(String raw) {
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      if (m['version'] != 1) return null;
      return ChapterProgress(
        slices: {
          for (final n in (m['slices'] as List).cast<String>())
            SliceLevel.values.byName(n),
        },
        bosses: (m['bosses'] as List).cast<int>().toSet(),
        lessonSteps: ((m['lessonSteps'] as List?) ?? const [])
            .cast<String>()
            .toSet(),
        partial: {
          for (final e in ((m['partial'] as Map?) ?? const {}).entries)
            e.key as String: e.value as int,
        },
      );
    } catch (_) {
      return null;
    }
  }
}

/// 进度存储：scope 带版本与册（`chapters.<版本>.<册>`），旧键 `chapters` 保留不删（PH-IN-25）。
/// 未指定版本册时只读写旧键（旧调用兼容）；指定后新键无数据且 [legacy] 为真时，
/// 从旧键迁移一份到新键（旧键本身不改，回退旧版本不丢进度）。
class ChapterProgressRepository {
  ChapterProgressRepository(
    this._storage, {
    required this.userId,
    this.scopeSuffix,
    this.legacy = true,
  });

  final ProgressStorage _storage;
  final UserId userId;

  /// 版本册后缀（如 `pep.g8a`）；空表示沿用旧键。
  final String? scopeSuffix;

  /// 是否允许从旧键迁移（仅默认册）。
  final bool legacy;

  static const legacyScope = 'chapters';

  ProgressKey _keyOf(String scope) =>
      ProgressKey(subject: SubjectCode.physics, userId: userId, scope: scope);

  ProgressKey get _key =>
      _keyOf(scopeSuffix == null ? legacyScope : '$legacyScope.$scopeSuffix');

  Future<ChapterProgress> load() async {
    try {
      var raw = await _storage.read(_key);
      var migrated = false;
      if (raw == null && scopeSuffix != null && legacy) {
        raw = await _storage.read(_keyOf(legacyScope));
        migrated = raw != null;
      }
      final p = raw == null ? null : ChapterProgress.tryParse(raw);
      if (p != null && migrated) await _storage.write(_key, p.toJson());
      return p ?? const ChapterProgress();
    } catch (_) {
      return const ChapterProgress();
    }
  }

  Future<void> save(ChapterProgress p) async {
    try {
      await _storage.write(_key, p.toJson());
    } catch (_) {}
  }
}
