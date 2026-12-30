import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/lessons.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:lelexue_chemistry/slices/fragment_words/fragment_words_page.dart';
import 'package:lelexue_chemistry/slices/learn/learn_page.dart';
import 'package:lelexue_chemistry/slices/pour_sort/invariant_level_page.dart';
import 'package:lelexue_chemistry/slices/pour_sort/pour_sort_page.dart';
import 'package:lelexue_chemistry/slices/triple_match/triple_match_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'support/units_without_story_films.dart';
import 'support/unlocked_storage.dart';

// C-IN-284：玩法页连续答错 2 次 →「回到学习」→ 学完回来换同考点、同星级的另一关。
// 用第五单元的知识点 k010（1★）：碎片拼词 fw-u05-k001、三合一 tm-u05-k001、倒水分类 ps-u05-k002 各一关。
const _kp = 'chemistry.g9.v1.u05.k010';

void main() {
  testWidgets('碎片拼词连错两次 → 回到学习 → 回来换成同考点的另一关', (t) async {
    final lesson = chemistryLessons.firstWhere((l) => l.ownsPoint(_kp));
    t.view.physicalSize = const Size(1905, 840);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final storage = await unlockedStorage(UserId('u-twin'));
    useUnitsWithoutStoryFilms(t);
    await t.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('u-twin'),
          storage: storage,
          subject: SubjectCode.chemistry,
          onExit: () {},
        ),
      ),
    );
    final entry = find.byKey(
      Key('chem-lesson-${lesson.id}-fragment-fw-u05-k001'),
    );
    await findInEntry(t, entry);
    await t.tap(entry);
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(find.byType(FragmentWordsPage), findsOneWidget);
    // 连错两次：按答案倒序拼。
    final page = t.widget<FragmentWordsPage>(find.byType(FragmentWordsPage));
    final lv = page.level;
    final target = lv.targets.first;
    Future<void> spellWrong() async {
      final used = <int>{};
      for (final f in target.answer.reversed) {
        final i = [
          for (var k = 0; k < lv.pool.length; k++)
            if (lv.pool[k] == f && !used.contains(k)) k,
        ].first;
        used.add(i);
        await t.ensureVisible(find.byKey(Key('fw-frag-$i')));
        await t.tap(find.byKey(Key('fw-frag-$i')));
        await t.pump();
      }
    }

    await spellWrong();
    await spellWrong();
    await t.ensureVisible(find.byKey(const Key('game-back-to-learn')));
    await t.tap(find.byKey(const Key('game-back-to-learn')));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(find.byType(LearnPage), findsOneWidget);
    // 学完（返回）后：不再是原来的碎片拼词关，换成同考点的三合一或倒水分类。
    final nav = t.state<NavigatorState>(find.byType(Navigator).first);
    nav.pop();
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(find.byType(LearnPage), findsNothing);
    final swapped =
        find.byType(TripleMatchPage).evaluate().isNotEmpty ||
        find.byType(PourSortPage).evaluate().isNotEmpty ||
        find.byType(InvariantLevelPage).evaluate().isNotEmpty;
    expect(swapped, isTrue);
    expect(
      find.byType(FragmentWordsPage).evaluate().isEmpty,
      isTrue,
      reason: '回来后应换成同考点的另一关，而不是原来的碎片拼词',
    );
  });
}
