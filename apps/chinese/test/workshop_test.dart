import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/chinese_progress.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/domain/lesson_progress.dart';
import 'package:lelexue_chinese/domain/radical_pick_adapter.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/workshop.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:lelexue_chinese/ui/workshop_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/widgets/widgets.dart' show LxButton;

import 'toc_fixture.dart';
import 'volume_paths.dart';

/// CH-66-e：汉字工坊（U1 样板）——三档、道理一句话、入口可达与进度键。
ChineseUnitData _data() => ChineseUnitData.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
      as Map<String, dynamic>,
);

UnitLearn _learn() => UnitLearn.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-learn-unit1.json').readAsStringSync())
      as Map<String, dynamic>,
);

Future<void> _finish(WidgetTester t, WorkshopTier tier) async {
  await t.tap(find.byKey(ValueKey('tier-${tier.name}')));
  await t.pumpAndSettle();
  var guard = 0;
  while (find.byKey(const ValueKey('workshop-principle')).evaluate().isEmpty &&
      guard++ < 50) {
    final w = t.widget<Text>(find.byKey(const ValueKey('workshop-radical')));
    final q = _data()
        .cardsOfLesson(1)
        .where((c) => c.radical == w.data)
        .map((c) => ValueKey('workshop-option-${c.id}'))
        .firstWhere((k) => find.byKey(k).evaluate().isNotEmpty);
    await t.tap(find.byKey(q));
    await t.pumpAndSettle();
  }
}

void main() {
  test('提高档候选字为本课全部候选字，基础档不变', () {
    final base = buildRadicalPickQuestions(_data(), lesson: 1);
    expect(workshopQuestionsFor(WorkshopTier.basic, base), same(base));
    final adv = workshopQuestionsFor(WorkshopTier.advanced, base);
    final all = {for (final q in base) ...q.options.map((o) => o.id)};
    expect(adv.length, base.length);
    for (final q in adv) {
      expect(q.options.map((o) => o.id).toSet(), all);
      expect(q.options.any((o) => o.id == q.answer.id), isTrue);
    }
  });

  test('道理一句话包含用到的偏旁', () {
    expect(workshopPrinciple(['氵', '木', '氵']), contains('「氵」「木」'));
    expect(workshopPrinciple(const []), isNotEmpty);
  });

  testWidgets('先选档，通关后给「你刚才用到的道理」并回调一次', (t) async {
    var done = 0;
    await t.pumpWidget(
      MaterialApp(
        home: WorkshopPage(
          lessonTitle: '第 1 课',
          config: buildRadicalPickConfig(_data(), (_) {}, lesson: 1),
          onComplete: () => done++,
        ),
      ),
    );
    expect(find.byKey(const ValueKey('workshop-tiers')), findsOneWidget);
    await _finish(t, WorkshopTier.standard);
    expect(find.byKey(const ValueKey('workshop-principle')), findsOneWidget);
    expect(find.textContaining('你刚才用到的道理'), findsOneWidget);
    expect(done, 1);
  });

  test('错题回收只留答错过的题，无错题为空', () {
    final base = buildRadicalPickQuestions(_data(), lesson: 1);
    final id = base[1].answer.id;
    final r = workshopRecycleQuestions(base, {id});
    expect(r.map((q) => q.answer.id), [id]);
    expect(workshopRecycleQuestions(base, {}), isEmpty);
  });

  testWidgets('答错后通关出现错题回收小关，只重做错题且不再回调通关', (t) async {
    var done = 0;
    final answers = <bool>[];
    await t.pumpWidget(
      MaterialApp(
        home: WorkshopPage(
          lessonTitle: '第 1 课',
          config: buildRadicalPickConfig(
            _data(),
            (a) => answers.add(a.correct),
            lesson: 1,
          ),
          onComplete: () => done++,
        ),
      ),
    );
    await t.tap(find.byKey(const ValueKey('tier-standard')));
    await t.pumpAndSettle();
    final radical = t
        .widget<Text>(find.byKey(const ValueKey('workshop-radical')))
        .data;
    final right = _data()
        .cardsOfLesson(1)
        .where((c) => c.radical == radical)
        .map((c) => 'workshop-option-${c.id}')
        .toSet();
    final wrongFinder = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('workshop-option-') &&
          !right.contains((w.key! as ValueKey<String>).value),
    );
    await t.tap(wrongFinder.first);
    await t.pumpAndSettle();
    expect(answers, [false]);
    Future<void> answerRight() async {
      final w = t.widget<Text>(find.byKey(const ValueKey('workshop-radical')));
      final k = _data()
          .cardsOfLesson(1)
          .where((c) => c.radical == w.data)
          .map((c) => ValueKey('workshop-option-${c.id}'))
          .firstWhere((k) => find.byKey(k).evaluate().isNotEmpty);
      await t.tap(find.byKey(k));
      await t.pumpAndSettle();
    }

    var guard = 0;
    while (find
            .byKey(const ValueKey('workshop-principle'))
            .evaluate()
            .isEmpty &&
        guard++ < 50) {
      await answerRight();
    }
    expect(done, 1);
    expect(find.byKey(const ValueKey('workshop-recycle')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('workshop-recycle')));
    await t.pumpAndSettle();
    expect(
      t.widget<Text>(find.byKey(const ValueKey('workshop-progress'))).data,
      '已完成 0 / 1',
    );
    await answerRight();
    expect(find.byKey(const ValueKey('workshop-principle')), findsOneWidget);
    expect(find.byKey(const ValueKey('workshop-recycle')), findsNothing);
    expect(done, 1);
  });

  testWidgets('入口：集齐知识卡后工坊开放，通关后「闯」灯亮', (t) async {
    await t.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final storage = InMemoryProgressStorage();
    final uid = UserId('u-workshop');
    final repo = ChineseProgressRepository(storage, userId: uid);
    // 未集齐：只学了第 1 课。
    await repo.completeStep(1, lessonStepKey(1, chineseLearnStep));
    Widget app() => MaterialApp(
      home: ChineseEntry(
        key: UniqueKey(),
        tocLoader: testTocLoader,
        userId: uid,
        storage: storage,
        onExit: () {},
        loader: () async => _data(),
        onAnswer: (_) {},
        storyLoader: (_) async => throw UnimplementedError(),
        unitLearnLoader: (_) async => _learn(),
      ),
    );
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.byKey(const ValueKey('step-workshop')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      t.widget<LxButton>(find.byKey(const ValueKey('step-workshop'))).onPressed,
      isNull,
    );

    // 集齐本单元全部课的卡。
    for (final l in _learn().lessons) {
      await repo.completeStep(1, lessonStepKey(l.lesson, chineseLearnStep));
    }
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.byKey(const ValueKey('step-workshop')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey('step-workshop-todo')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('step-workshop')));
    await t.pumpAndSettle();
    expect(find.byType(WorkshopPage), findsOneWidget);
    await _finish(t, WorkshopTier.basic);
    expect(find.byKey(const ValueKey('workshop-principle')), findsOneWidget);
    final p = await repo.load(1);
    expect(p.completedSteps, contains('lesson1.workshop'));
  });
}
