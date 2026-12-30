import 'dart:convert';

import 'package:lelexue_math/catalog/math_catalog.dart' show loadMathCatalog;
import 'package:lelexue_physics/core/catalog.dart' show PhysicsCatalog;
import 'package:lelexue_physics/core/chapter_progress.dart'
    show ChapterProgressRepository;
import 'package:lelexue_math/progress/math_progress.dart' show MathProgress;
import 'package:lelexue_math/unit01/unit01_loader.dart' show loadMathAsset;
import 'package:lelexue_math/units/lesson_pages.dart' show learnLessonId;
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/growth/growth_summary.dart';

/// 仅演示/截图用：构建时传 `--dart-define=HUB_DEMO_PROGRESS=true` 才启用，正式构建不传即无影响。
const bool hubDemoProgress = bool.fromEnvironment('HUB_DEMO_PROGRESS');

/// 演示进度：每科按知识点编号顺序「学过」前几个（数学 6、英语 5、其余 2～3），
/// 学习时间递增，所以「最后学到的一课」是该序列的最后一个。数据全部来自各科名称表，不写死内容。
class DemoMasterySource implements MasterySummarySource {
  DemoMasterySource(this.names, {this.counts = const {
    SubjectCode.math: 6,
    SubjectCode.english: 5,
    SubjectCode.chinese: 3,
    SubjectCode.physics: 2,
    SubjectCode.chemistry: 2,
  }});

  final Map<SubjectCode, Map<String, String>> names;
  final Map<SubjectCode, int> counts;

  @override
  Future<Map<SubjectCode, List<MasteryRecord>>> fetch(String userId) async {
    final base = DateTime.now().toUtc().subtract(const Duration(days: 3));
    final out = <SubjectCode, List<MasteryRecord>>{};
    for (final e in names.entries) {
      final ids = e.value.keys.toList()..sort();
      final n = (counts[e.key] ?? 2).clamp(0, ids.length);
      out[e.key] = [
        for (var i = 0; i < n; i++)
          MasteryRecord(
            knowledgePointId: ids[i],
            level: 1 + (i % 3),
            achievedAt: base.add(Duration(hours: i * 4)),
          ),
      ];
    }
    return out;
  }
}

/// 演示用：给数学页写入本机进度（前 6 个非拓展课已学、各知识点 1★、经验 140），
/// 与首页演示数据一致。键与数学自己的存取一致（旧键，数学读取时回落到人教版三上）。
Future<void> seedDemoMathProgress(String userId) async {
  if (!hubDemoProgress) return;
  final c = await loadMathCatalog(loadMathAsset);
  final lessons = c.lessons.where((l) => !l.extension).take(6).toList();
  final awarded = <String>{
    for (final l in lessons)
      for (final k in l.kps)
        '${l.kpPrefix}.u${l.unitNo.toString().padLeft(2, '0')}.$k|1',
  };
  final store = ProgressStorageHolder.current;
  final uid = UserId(userId);
  await store.write(
    ProgressKey(subject: SubjectCode.math, userId: uid, scope: 'learned'),
    jsonEncode({
      'version': 1,
      'lessons': [for (final l in lessons) learnLessonId(l)],
    }),
  );
  await store.write(
    ProgressKey(subject: SubjectCode.math, userId: uid, scope: 'progress'),
    MathProgress(xp: 140, awarded: awarded).toJson(),
  );
}

/// 演示用：给物理页写入本机进度（第一章前两节「学」已完成），与首页演示数据一致。
Future<void> seedDemoPhysicsProgress(String userId) async {
  if (!hubDemoProgress) return;
  final cat = await PhysicsCatalog.ensureLoaded();
  final repo = ChapterProgressRepository(
    ProgressStorageHolder.current,
    userId: UserId(userId),
    scopeSuffix: cat.scopeSuffix,
    legacy: cat.legacyProgress,
  );
  final p = await repo.load();
  await repo.save(p.withLessonStep(1, 1, 'learn').withLessonStep(1, 2, 'learn'));
}
