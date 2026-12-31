// 物理考试适配：单元（章）测试、期中、期末（决定 0096/0097）。
// 组卷、评分、存储、页面和整场流程都用共通 packages/shared/lib/exam；这里只接物理的数据和开放条件。
// 换册只换数据：路径由目录的 root（assets/<版本>/<册>/）拼出。
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart';
import 'package:shared/progress/progress_store.dart';

import '../core/catalog.dart';
import '../core/physics_assets.dart';

String _examDir() => '${PhysicsCatalog.current.root}exam/';

String physicsExamSpecPath() =>
    '${_examDir()}physics-${PhysicsCatalog.current.volume}-exam-spec.json';

/// 单元（章）考试题文件：unitId 如 ch01。
String physicsExamItemsPath(String unitId) =>
    '${_examDir()}physics-${PhysicsCatalog.current.volume}-$unitId-exam-items.json';

Future<ExamSpec> loadPhysicsExamSpec({Future<String> Function(String)? read}) async {
  final c = PhysicsCatalog.current;
  return JsonExamSpecSource((edition, volume) => (read ?? loadPhysicsString)(physicsExamSpecPath()))
      .load(editionId: c.edition, volume: c.volume);
}

Future<List<ExamQuestion>> loadPhysicsExamBank(Iterable<String> unitIds, {Future<String> Function(String)? read}) =>
    loadExamBank([for (final u in unitIds) physicsExamItemsPath(u)], read ?? loadPhysicsString);

/// 开放条件：范围内各课都「学」过且「练」过（≈2★，3★ 间隔复习不是条件）。没到不锁死，只提示还差几课；全解锁开关恒开放。
ExamReadiness physicsExamReadiness({
  required Iterable<int> chapters,
  required bool Function(int chapter, int lesson) lessonReady,
  required int Function(int chapter) lessonCount,
  bool unlockAll = false,
}) {
  var remaining = 0;
  for (final ch in chapters) {
    for (var l = 1; l <= lessonCount(ch); l++) {
      if (!lessonReady(ch, l)) remaining++;
    }
  }
  return ExamReadiness(
    ready: unlockAll || remaining == 0,
    remainingLessons: unlockAll ? 0 : remaining,
    unlockAll: unlockAll,
  );
}

/// 打开一场考试。[onStudyLesson] 参数是课键（如 ch01-l2）。
Future<void> openPhysicsExam(
  BuildContext context, {
  required UserId userId,
  required ProgressStorage storage,
  required ExamScope scope,
  required String title,
  required ExamSpec spec,
  required List<ExamQuestion> bank,
  required ExamReadiness readiness,
  required void Function(String lessonKey) onStudyLesson,
  ExamSync? sync,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (ctx) => ExamFlow(
        subject: SubjectCode.physics,
        scope: scope,
        title: title,
        spec: spec,
        bank: bank,
        userId: userId,
        storage: storage,
        readiness: readiness,
        sync: sync,
        onStudyLesson: (id) {
          Navigator.of(ctx).pop();
          onStudyLesson(id);
        },
        onExit: () => Navigator.of(ctx).pop(),
      ),
    ),
  );
}
