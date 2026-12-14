// 物理章节进度（全面自评 2026-12-13）：第一章 P1→P4 闯关与各章 Boss 通过记录。
// physics.md 第 3 节：章 Boss 通过后解锁下一章；第一章始终开放。
// 按 UserId 存在学科存储（0031 第 1 条）；共通持久存储（S-38）就绪前由入口传入进程内存储。
import 'dart:convert';

import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'lessons.dart';
import 'slice_progress.dart';

const int physicsChapterCount = 6;

class ChapterProgress {
  const ChapterProgress({
    this.slices = const {},
    this.bosses = const {},
    Set<String> lessonSteps = const {},
    // ignore: prefer_initializing_formals
  }) : _lessonSteps = lessonSteps;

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
        lessonSteps: {
          ..._lessonSteps,
          lessonStepKey(chapter, lesson, stepId),
        },
      );

  final Set<SliceLevel> slices;

  /// 已通过 Boss 的章号（1–6）。
  final Set<int> bosses;

  SliceProgress get slice => SliceProgress(slices);

  bool isChapterUnlocked(int chapter) =>
      chapter <= 1 || bosses.contains(chapter - 1);

  ChapterProgress withSlice(SliceLevel l) =>
      ChapterProgress(
        slices: {...slices, l},
        bosses: bosses,
        lessonSteps: _lessonSteps,
      );

  ChapterProgress withBoss(int chapter) =>
      ChapterProgress(
        slices: slices,
        bosses: {...bosses, chapter},
        lessonSteps: _lessonSteps,
      );

  String toJson() => jsonEncode({
        'version': 1,
        'slices': [for (final s in slices) s.name]..sort(),
        'bosses': bosses.toList()..sort(),
        'lessonSteps': _lessonSteps.toList()..sort(),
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
      );
    } catch (_) {
      return null;
    }
  }
}

class ChapterProgressRepository {
  ChapterProgressRepository(this._storage, {required this.userId});

  final ProgressStorage _storage;
  final UserId userId;

  ProgressKey get _key => ProgressKey(
        subject: SubjectCode.physics,
        userId: userId,
        scope: 'chapters',
      );

  Future<ChapterProgress> load() async {
    try {
      final raw = await _storage.read(_key);
      return (raw == null ? null : ChapterProgress.tryParse(raw)) ??
          const ChapterProgress();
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
