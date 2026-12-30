// 「闯」从课入口走一遍：入口列表里点每个单元的「闯 · …」按钮，进配方页，选基础档，
// 按步骤做完（卡片先点、再点台面，选择步点正确项），走到结算，回到入口再点下一个。
// 两种屏幕各一遍。配方页本身的真拖拽通关见 playthrough_sizes_test。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/lessons.dart';
import 'package:lelexue_chemistry/content/recipe_data.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'support/units_without_story_films.dart';
import 'support/unlocked_storage.dart';

const _sizes = <String, Size>{
  '宽屏 1905×840': Size(1905, 840),
  '手机 360×640': Size(360, 640),
};

void main() {
  final recipes = parseRecipes(
    File('assets/rj/g9a/data/recipes.json').readAsStringSync(),
  );
  for (final e in _sizes.entries) {
    testWidgets('从课入口玩「闯」到结算 · ${e.key}', (t) async {
      t.view.physicalSize = e.value;
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      final storage = await unlockedStorage(UserId('u-chuang'));
      useUnitsWithoutStoryFilms(t);
      await t.pumpWidget(
        MaterialApp(
          home: buildSubjectEntry(
            userId: UserId('u-chuang'),
            storage: storage,
            subject: SubjectCode.chemistry,
            onExit: () {},
          ),
        ),
      );
      var done = 0;
      for (final r in recipes) {
        final lesson = chemistryLessons.where(
          (l) => recipeIn(recipes, l.id) == r,
        );
        if (lesson.isEmpty) continue;
        final btn = find.byKey(Key('chem-lesson-${lesson.first.id}-challenge'));
        await findInEntry(t, btn);
        await t.tap(btn);
        for (var i = 0; i < 6; i++) {
          await t.pump(const Duration(milliseconds: 300));
        }
        await t.tap(find.byKey(const Key('recipe-tier-basic')));
        await t.pumpAndSettle();
        Future<void> pick(String card, String zone) async {
          final c = find.byKey(Key('recipe-card-$card'));
          final z = find.byKey(Key('recipe-zone-$zone'));
          await t.ensureVisible(c);
          await t.pump();
          await t.tap(c);
          await t.pump();
          await t.ensureVisible(z);
          await t.pump();
          await t.tap(z);
          await t.pumpAndSettle();
        }

        for (final st in r.steps) {
          if (st.handsOn) {
            for (final o in st.ops) {
              await pick(o.card, o.zone);
            }
          } else {
            await t.ensureVisible(find.text(st.correct));
            await t.tap(find.text(st.correct));
            await t.pumpAndSettle();
          }
        }
        final fin = find.byKey(const Key('recipe-finish'));
        if (fin.evaluate().isEmpty &&
            find
                .byKey(const Key('recipe-finish-title'))
                .evaluate()
                .isNotEmpty) {
          await t.scrollUntilVisible(
            fin,
            300,
            scrollable: find.byType(Scrollable).first,
          );
        }
        if (fin.evaluate().isNotEmpty) {
          await t.ensureVisible(fin);
          await t.tap(fin);
          await t.pumpAndSettle();
        }
        expect(
          find.byKey(const Key('chem-settlement')),
          findsOneWidget,
          reason: '${r.lessonShortId} 从入口进「闯」应走到结算',
        );
        done++;
        // 回到入口列表，再点下一个。
        t
            .state<NavigatorState>(find.byType(Navigator).first)
            .popUntil((route) => route.isFirst);
        await t.pumpAndSettle();
      }
      expect(done, recipes.length, reason: '每个配方都要从入口点到');
    });
  }
}
