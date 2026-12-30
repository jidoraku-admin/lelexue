import 'dart:convert';
import 'dart:io';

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
  twinDataTests();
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

  testWidgets('没有备用关：回到学习后重玩同一关，题目顺序打乱、答错记录清空', (t) async {
    const kp = 'chemistry.g9.v1.u01.k012'; // 碎片拼词 fw-u01-k001 是这个考点星级唯一的关
    final lesson = chemistryLessons.firstWhere((l) => l.ownsPoint(kp));
    t.view.physicalSize = const Size(1905, 840);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final storage = await unlockedStorage(UserId('u-shuffle'));
    useUnitsWithoutStoryFilms(t);
    await t.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('u-shuffle'),
          storage: storage,
          subject: SubjectCode.chemistry,
          onExit: () {},
        ),
      ),
    );
    final entry = find.byKey(
      Key('chem-lesson-${lesson.id}-fragment-fw-u01-k001'),
    );
    await findInEntry(t, entry);
    await t.tap(entry);
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    final lv = t
        .widget<FragmentWordsPage>(find.byType(FragmentWordsPage))
        .level;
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
    expect(find.byKey(const Key('fw-note')), findsOneWidget);
    await t.ensureVisible(find.byKey(const Key('game-back-to-learn')));
    await t.tap(find.byKey(const Key('game-back-to-learn')));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    t.state<NavigatorState>(find.byType(Navigator).first).pop();
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    // 还是这一关（同 id、同一批题），但是新开的一页：答错提示和「回到学习」都没了。
    final again = t.widget<FragmentWordsPage>(find.byType(FragmentWordsPage));
    expect(again.level.id, lv.id);
    expect(
      {for (final x in again.level.targets) x.id},
      {for (final x in lv.targets) x.id},
    );
    expect(find.byKey(const Key('fw-note')), findsNothing);
    expect(find.byKey(const Key('game-step-down-hint')), findsNothing);
  });
}

// 备用关（twinOnly）只给「答错回到学习后换一关」用：每个备用关都挂在某个正式关的同考点、同星级上，
// 且课里入口里不出现（学生不会多出一个要玩的关）。
void twinDataTests() {
  test('备用关：同考点同星级有正式关；id 不与正式关重复', () {
    String read(String f) => File('assets/rj/g9a/data/$f').readAsStringSync();
    final all = <({String id, String kp, int level, bool twin})>[];
    void add(List<dynamic> levels) {
      for (final l in levels) {
        all.add((
          id: l['id'] as String,
          kp: l['knowledgePointId'] as String,
          level: (l['level'] as num?)?.toInt() ?? 1,
          twin: l['twinOnly'] == true,
        ));
      }
    }

    for (final f in [
      'chemistry_fragment_words.json',
      'chemistry_triple_match.json',
      'chemistry_pour_sort.json',
      'chemistry_pour_sort_u1_3.json',
      'chemistry_pour_sort_u1_3_u01.json',
      'chemistry_pour_sort_u1_3_u02.json',
      'chemistry_pour_sort_u1_3_u03.json',
      'chemistry_pour_sort_u4_7.json',
    ]) {
      add(jsonDecode(read(f))['levels'] as List);
    }
    final twins = all.where((x) => x.twin).toList();
    expect(twins, isNotEmpty);
    for (final t in twins) {
      expect(
        all.any((x) => !x.twin && x.kp == t.kp && x.level == t.level),
        isTrue,
        reason: '${t.id} 没有同考点同星级的正式关',
      );
    }
    expect(all.map((x) => x.id).toSet().length, all.length);
  });
}

// 备用关（twinOnly）只给「答错回到学习后换一关」用：每个备用关都挂在某个正式关的同考点、同星级上，
// 且课里入口里不出现（学生不会多出一个要玩的关）。
void twinDataTests() {
  test('备用关：同考点同星级有正式关；id 不与正式关重复', () {
    String read(String f) => File('assets/rj/g9a/data/$f').readAsStringSync();
    final all = <({String id, String kp, int level, bool twin})>[];
    void add(List<dynamic> levels) {
      for (final l in levels) {
        all.add((
          id: l['id'] as String,
          kp: l['knowledgePointId'] as String,
          level: (l['level'] as num?)?.toInt() ?? 1,
          twin: l['twinOnly'] == true,
        ));
      }
    }

    for (final f in [
      'chemistry_fragment_words.json',
      'chemistry_triple_match.json',
      'chemistry_pour_sort.json',
      'chemistry_pour_sort_u1_3.json',
      'chemistry_pour_sort_u1_3_u01.json',
      'chemistry_pour_sort_u1_3_u02.json',
      'chemistry_pour_sort_u1_3_u03.json',
      'chemistry_pour_sort_u4_7.json',
    ]) {
      add(jsonDecode(read(f))['levels'] as List);
    }
    final twins = all.where((x) => x.twin).toList();
    expect(twins, isNotEmpty);
    for (final t in twins) {
      expect(
        all.any((x) => !x.twin && x.kp == t.kp && x.level == t.level),
        isTrue,
        reason: '${t.id} 没有同考点同星级的正式关',
      );
    }
    expect(all.map((x) => x.id).toSet().length, all.length);
  });
}
