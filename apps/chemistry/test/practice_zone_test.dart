import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/lessons.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'support/units_without_story_films.dart';
import 'support/unlocked_storage.dart';

// 「练一练」区：只考记忆、名称与符号配对的关卡（目录 practiceIds）单独放一区，
// 不算游戏；关卡、星级、掌握度照常，不能因标 practice 而失去入口。
const _data = 'assets/rj/g9a/data/';

Map<String, String> _levelKp() {
  final out = <String, String>{};
  for (final f in [
    'chemistry_fragment_words.json',
    'chemistry_triple_match.json',
    // 倒水分类关里纯记忆、重复的也归练一练（如 ps-u01-kp005、第一到三单元补关）。
    'chemistry_pour_sort.json',
    'chemistry_pour_sort_u1_3.json',
    'chemistry_pour_sort_u1_3_u02.json',
    'chemistry_pour_sort_u1_3_u03.json',
    'chemistry_pour_sort_u4_7.json',
  ]) {
    final m = jsonDecode(File('$_data$f').readAsStringSync()) as Map;
    for (final l in m['levels'] as List) {
      out[l['id'] as String] = l['knowledgePointId'] as String;
    }
  }
  return out;
}

void main() {
  test('practiceIds：每个 id 都是本课知识点下真实存在的碎片拼词、三合一或倒水分类关卡，且不跨课重复', () {
    final kp = _levelKp();
    final seen = <String>{};
    var total = 0;
    for (final l in chemistryLessons) {
      for (final id in l.practiceIds) {
        total++;
        if (l.entries.any((e) => (e.page.isEmpty ? e.label : e.page) == id)) {
          // 课内入口（分类篮、现象播放、安全讲解等）按 page（无 page 用 label）标练一练。
          expect(seen.add(id), isTrue, reason: '$id 重复标注');
          continue;
        }
        if (RegExp(r'^extra-[123]$').hasMatch(id)) {
          // 按课补的三选一步骤（extra-星级）只考记忆，也可标练一练。
          expect(seen.add('${l.id}/$id'), isTrue, reason: '$id 重复标注');
          continue;
        }
        if (l.plays.contains(id)) {
          // 玩法条目（预测、搭建、排序、旋钮）也可标练一练，按本课玩法键归属。
          expect(seen.add(id), isTrue, reason: '$id 重复标注');
          continue;
        }
        if (l.entries.any((e) => e.page == id)) {
          // 分类篮等专用入口也可标练一练，按本课入口的 page 归属。
          expect(seen.add(id), isTrue, reason: '$id 重复标注');
          continue;
        }
        expect(kp.containsKey(id), isTrue, reason: '${l.id} 的 $id 不存在');
        expect(l.ownsPoint(kp[id]!), isTrue, reason: '$id 不属于 ${l.id}');
        expect(seen.add(id), isTrue, reason: '$id 重复标注');
      }
    }
    expect(total, greaterThan(0));
  });

  test('标 practice 不改变覆盖：每个被标的关卡仍由本课入口渲染（按知识点归属）', () {
    final kp = _levelKp();
    for (final l in chemistryLessons.where((l) => l.practiceIds.isNotEmpty)) {
      for (final id in l.practiceIds.where(kp.containsKey)) {
        // 入口按 lesson.ownsPoint(知识点) 渲染；标 practice 只换所在区，不换归属。
        expect(l.ownsPoint(kp[id]!), isTrue);
      }
    }
  });

  testWidgets('课题1：「练一练」区单列，默认 2 关，其余折叠，展开后关卡都在', (tester) async {
    tester.view.physicalSize = const Size(390, 10000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final storage = await unlockedStorage(UserId('u-practice'));
    useUnitsWithoutStoryFilms(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('u-practice'),
          storage: storage,
          subject: SubjectCode.chemistry,
          onExit: () {},
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await findInEntry(tester, find.byKey(const Key('chem-lesson-u04.l1')));
    final l1 = chemistryLessons.firstWhere((l) => l.id == 'u04.l1');
    final kp = _levelKp();
    expect(
      l1.practiceIds
          .where((id) => kp.containsKey(id) && !id.startsWith('ps'))
          .length,
      greaterThan(2),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pumpAndSettle();
    final title = find.byKey(const Key('chem-lesson-u04.l1-practice-title'));
    await findInEntry(tester, title);
    expect(title, findsOneWidget);
    final more = find.byKey(const Key('chem-lesson-u04.l1-practice-more'));
    expect(more, findsOneWidget);
    // 展开前后：「更多练一练」折叠里的关卡展开后都能找到入口。
    final moreBtn = find.descendant(
      of: more,
      matching: find.textContaining('更多练一练（'),
    );
    expect(moreBtn, findsOneWidget);
    await tester.tap(moreBtn);
    await tester.pumpAndSettle();
    expect(find.text('收起'), findsWidgets);
    final shown = find
        .byWidgetPredicate((w) {
          final k = w.key;
          return k is ValueKey<String> &&
              RegExp(r'^chem-lesson-u04\.l1-(fragment|triple)-')
                  .hasMatch(k.value);
        })
        .evaluate()
        .map((e) => (e.widget.key as ValueKey<String>).value)
        .toSet();
    // 展开后，标为练一练的关卡一个不少。
    expect(
      shown.length,
      l1.practiceIds
          .where((id) => kp.containsKey(id) && !id.startsWith('ps'))
          .length,
    );
  });
}
