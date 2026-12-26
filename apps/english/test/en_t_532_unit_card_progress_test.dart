import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/lesson_catalog.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit_summary.dart';
import 'package:lelexue_english/data/question_type_bank.dart';
import 'package:lelexue_english/data/unit_repository.dart';
import 'package:lelexue_english/ui/unit_list_page.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('EN-T-532 学过课的单元卡不再显示未开始', () async {
    final unit = await const UnitRepository().load('assets/data/pep/unit3.json');
    final banks =
        await const QuestionTypeBankRepository().load('assets/data/pep/unit3.json');
    final lessons = lessonsOf(unit, banks: banks);
    expect(lessons.length, greaterThanOrEqualTo(3));

    final none = UnitSummary.of(unit, Progress(), banks: banks);
    expect(unitStatusOf(none), UnitStatus.notStarted);

    final p = Progress();
    p.markLearned(1);
    final one = UnitSummary.of(unit, p, banks: banks);
    expect(one.lessonsLearned, 1);
    expect(unitStatusOf(one), UnitStatus.inProgress);

    final all = Progress();
    for (final l in lessons) {
      all.markLearned(l.number);
      for (final s in l.steps) {
        all.stars[s.level.id] = 3;
      }
    }
    final done = UnitSummary.of(unit, all, banks: banks);
    expect(done.lessonsDone, done.lessonsTotal);
    expect(unitStatusOf(done), UnitStatus.done);
    expect(unitStarsOf(done), 3);
  });
}
