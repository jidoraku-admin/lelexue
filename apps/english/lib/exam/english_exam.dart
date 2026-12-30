// 英语期中、期末入口的开放条件（单元测试的数据与整场流程在 english_exam_data.dart、english_exam_flow.dart）。
import 'package:shared/exam.dart';

import '../data/progress_store.dart';
import '../data/question_type_bank.dart';
import '../data/unit_index.dart';
import '../data/unit_repository.dart';
import '../domain/lesson_catalog.dart';
import '../domain/progress.dart';
import '../domain/unit.dart';
import '../domain/unlock_all.dart';

/// 开放条件：本单元各课（有题的）都达到 2★。没到不锁死，只提示还差几课；全解锁开关恒开放。
ExamReadiness englishUnitReadiness(Unit unit, Progress progress, Map<String, String> banks) {
  final lessons = lessonsOf(unit, banks: banks);
  final remaining = lessons.where((l) => lessonStars(progress, l, unit: unit) < 2).length;
  return ExamReadiness(
    ready: englishUnlockAll || remaining == 0,
    remainingLessons: englishUnlockAll ? 0 : remaining,
    unlockAll: englishUnlockAll,
  );
}

/// 期中、期末：范围内各单元都读一遍进度，累计还差几课。
Future<ExamReadiness> englishScopeReadiness(Iterable<UnitIndexEntry> units) async {
  var remaining = 0;
  for (final e in units) {
    final unit = await const UnitRepository().load(e.assetPath);
    final banks = await const QuestionTypeBankRepository().load(e.assetPath);
    final progress = await ProgressStore(unitCode: unit.code).load();
    remaining += englishUnitReadiness(unit, progress, banks).remainingLessons;
  }
  return ExamReadiness(
    ready: englishUnlockAll || remaining == 0,
    remainingLessons: englishUnlockAll ? 0 : remaining,
    unlockAll: englishUnlockAll,
  );
}
