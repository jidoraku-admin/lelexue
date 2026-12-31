// 语文考试适配：单元测试、期中、期末（决定 0096/0097）。
// 组卷、评分、存储、页面和整场流程都用共通 packages/shared/lib/exam；这里只接语文的数据和开放条件。
// 换册只换数据：文件名由册码拼出（assets/exam/chinese-<册>-...），不写死课本内容。
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart';
import 'package:shared/progress/progress_store.dart';

import '../data/asset_paths.dart';

String chineseExamSpecPath(String volume) =>
    'assets/exam/chinese-$volume-exam-spec.json';

/// 单元考试题文件：unitId 如 u01。
String chineseExamItemsPath(String volume, String unitId) =>
    'assets/exam/chinese-$volume-unit${unitId.substring(1)}-exam-items.json';

/// 先带包前缀（hub 依赖引用），再不带（独立运行与测试）。
Future<String> loadChineseExamString(String path) async {
  try {
    return await rootBundle.loadString('packages/lelexue_chinese/$path');
  } catch (_) {
    return rootBundle.loadString(path);
  }
}

Future<ExamSpec> loadChineseExamSpec({
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
  Future<String> Function(String)? read,
}) => JsonExamSpecSource(
  (e, v) => (read ?? loadChineseExamString)(chineseExamSpecPath(v)),
).load(editionId: edition, volume: volume);

Future<List<ExamQuestion>> loadChineseExamBank(
  Iterable<String> unitIds, {
  String volume = defaultChineseVolume,
  Future<String> Function(String)? read,
}) => loadExamBank([
  for (final u in unitIds) chineseExamItemsPath(volume, u),
], read ?? loadChineseExamString);

/// 考试课编号（如 u1-l4、u1-garden）转成 (单元号, 课号)；园地没有课号。
({int unit, int? lesson})? chineseExamLessonRef(String lessonId) {
  final m = RegExp(r'^u(\d+)-(?:l(\d+)|garden)$').firstMatch(lessonId);
  if (m == null) return null;
  return (
    unit: int.parse(m.group(1)!),
    lesson: m.group(2) == null ? null : int.parse(m.group(2)!),
  );
}

/// 考试单元编号（u03）转单元号。
int? chineseExamUnitNo(String unitId) =>
    int.tryParse(unitId.replaceFirst('u', ''));

/// 开放条件：范围内各课都「学」过且「练」过（≈2★，3★ 间隔复习不是条件）。没到不锁死，只提示还差几课；全解锁开关恒开放。
ExamReadiness chineseExamReadiness(
  int remainingLessons, {
  bool unlockAll = false,
}) => ExamReadiness(
  ready: unlockAll || remainingLessons == 0,
  remainingLessons: unlockAll ? 0 : remainingLessons,
  unlockAll: unlockAll,
);

/// 打开一场考试。[onStudyLesson] 参数是考试课编号（如 u1-l2）。
Future<void> openChineseExam(
  BuildContext context, {
  required UserId userId,
  required ProgressStorage storage,
  required ExamScope scope,
  required String title,
  required ExamSpec spec,
  required List<ExamQuestion> bank,
  required ExamReadiness readiness,
  required void Function(String lessonId) onStudyLesson,
  ExamSync? sync,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (ctx) => ExamFlow(
        subject: SubjectCode.chinese,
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
