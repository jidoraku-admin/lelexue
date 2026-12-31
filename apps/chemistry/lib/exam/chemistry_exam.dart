// 化学考试适配：单元测试、期中、期末（决定 0096/0097）。
// 组卷、评分、存储、页面和整场流程都用共通 packages/shared/lib/exam；这里只接化学的数据和开放条件。
// 换册只换数据：版本、册读自 [ChemistryEdition.current]（editions.json）。
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart';
import 'package:shared/progress/progress_store.dart';

import '../content/chemistry_assets.dart';
import '../content/chemistry_edition.dart';
import '../content/lessons.dart';
import '../content/question.dart';
import '../scoring/chemistry_scoring.dart';

String _examDir() => 'assets/${ChemistryEdition.current.edition}/exam';
String _name() => 'chemistry-${ChemistryEdition.current.volume}';

String chemistryExamSpecPath() => '${_examDir()}/${_name()}-exam-spec.json';

/// 单元考试题文件：unitId 如 u01。
String chemistryExamItemsPath(String unitId) => '${_examDir()}/${_name()}-$unitId-exam-items.json';

Future<ExamSpec> loadChemistryExamSpec({Future<String> Function(String)? read}) {
  final c = ChemistryEdition.current;
  return JsonExamSpecSource((edition, volume) => (read ?? chemistryBundle.loadString)(chemistryExamSpecPath()))
      .load(editionId: c.edition, volume: c.volume);
}

Future<List<ExamQuestion>> loadChemistryExamBank(Iterable<String> unitIds, {Future<String> Function(String)? read}) =>
    loadExamBank([for (final u in unitIds) chemistryExamItemsPath(u)], read ?? chemistryBundle.loadString);

/// 考试里的课编号（chemistry.g9.v1.u01.l1）→ 应用内课编号（u01.l1）。认不出返回 null。
String? chemistryExamLessonId(String examLessonId) {
  final m = RegExp(r'(u\d{2}\.l\d+)$').firstMatch(examLessonId);
  return m?.group(1);
}

/// 本课是否够开考（≈2★）：2★ 步已达标；没有 2★ 题的课看 1★ 步；一道题都没有（纯玩法课）不设门槛。
bool chemistryLessonReadyForExam(ChemistryLesson lesson, Iterable<Question> unitQuestions, ChemistryScoring scoring) {
  final two = lessonStepDone(lesson, 2, unitQuestions, scoring);
  if (two != null) return two;
  final one = lessonStepDone(lesson, 1, unitQuestions, scoring);
  return one ?? true;
}

ExamReadiness chemistryExamReadiness(int remainingLessons, {bool unlockAll = false}) => ExamReadiness(
      ready: unlockAll || remainingLessons == 0,
      remainingLessons: unlockAll ? 0 : remainingLessons,
      unlockAll: unlockAll,
    );

/// 打开一场考试。[onStudyLesson] 参数是应用内课编号（如 u01.l1）。
Future<void> openChemistryExam(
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
        subject: SubjectCode.chemistry,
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
          final own = chemistryExamLessonId(id);
          if (own != null) onStudyLesson(own);
        },
        onExit: () => Navigator.of(ctx).pop(),
      ),
    ),
  );
}
