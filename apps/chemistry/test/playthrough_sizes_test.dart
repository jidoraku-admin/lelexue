// 每种玩法在两种屏幕（宽屏 1905×840、手机 360×640）下，用真实点击把每一关走到结算；
// 每关先故意答错一次，确认出现讲解/提示。判定与按键沿用各玩法既有测试的做法。
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/basket_model.dart';
import 'package:lelexue_chemistry/slices/basket/basket_page.dart';
import 'package:lelexue_chemistry/content/particle_bench_model.dart';
import 'package:lelexue_chemistry/slices/particle/particle_bench_page.dart';
import 'package:lelexue_chemistry/content/valence_build_model.dart';
import 'package:lelexue_chemistry/slices/valence/valence_build_page.dart';
import 'package:lelexue_chemistry/content/build_loader.dart';
import 'package:lelexue_chemistry/content/recipe_data.dart';
import 'package:lelexue_chemistry/learn/challenge_progress.dart';
import 'package:lelexue_chemistry/slices/recipe/recipe_page.dart';
import 'package:shared/progress/progress_store.dart';

import 'package:lelexue_chemistry/content/sort_loader.dart';
import 'package:lelexue_chemistry/slices/f02_sort/sort_page.dart';
import 'package:lelexue_chemistry/content/build_run_model.dart';
import 'package:lelexue_chemistry/slices/f01_build/build_page.dart';
import 'package:lelexue_chemistry/slices/f01_build/build_run_page.dart';
import 'package:lelexue_chemistry/content/pour_sort_model.dart';
import 'package:lelexue_chemistry/content/fragment_words_model.dart';
import 'package:lelexue_chemistry/content/triple_match_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/fragment_words/fragment_words_page.dart';
import 'package:lelexue_chemistry/slices/pour_sort/pour_sort_page.dart';
import 'package:lelexue_chemistry/slices/triple_match/triple_match_page.dart';
import 'package:shared/core/core.dart';

const _sizes = <String, Size>{
  '宽屏 1905×840': Size(1905, 840),
  '手机 360×640': Size(360, 640),
};

Future<void> _size(WidgetTester t, Size s) async {
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
}

Future<void> _tapKey(WidgetTester t, String key) async {
  final f = find.byKey(Key(key));
  expect(f, findsOneWidget, reason: '找不到 $key');
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pump();
}

Future<void> _tapText(WidgetTester t, String x) async {
  final f = find.text(x);
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pump();
}

String _file(String p) => File('assets/rj/g9a/data/$p').readAsStringSync();

/// 真拖拽：把 [from] 拖到 [to]。顶部固定条（约 110px）会盖住下面的目标，
/// 所以先把目标拉到固定条下面；零件和目标放不进同一屏时拖不动，
/// 改用「先点零件、再点目标」并记入 [needTap]。返回是否真的拖了。
Future<bool> _realDrag(
  WidgetTester t,
  Finder from,
  Finder to,
  List<String> needTap,
  String tag,
) async {
  final h = t.view.physicalSize.height;
  bool onScreen(Finder f) {
    final r = t.getRect(f);
    return r.top >= 110 && r.bottom <= h;
  }

  await t.ensureVisible(from);
  await t.pump();
  if (!onScreen(to)) {
    await t.ensureVisible(to);
    await t.pump();
    final top = t.getRect(to).top;
    if (top < 110) {
      final sc = t.state<ScrollableState>(find.byType(Scrollable).first);
      sc.position.jumpTo(sc.position.pixels - (110 - top));
      await t.pump();
    }
  }
  if (t.getRect(from).bottom <= h && t.getRect(from).top >= 0 && onScreen(to)) {
    final a = t.getCenter(from);
    final b = t.getCenter(to);
    final g = await t.startGesture(a);
    await t.pump(const Duration(milliseconds: 50));
    for (var i = 1; i <= 8; i++) {
      await g.moveTo(Offset.lerp(a, b, i / 8)!);
      await t.pump(const Duration(milliseconds: 30));
    }
    await g.up();
    await t.pumpAndSettle();
    return true;
  }
  needTap.add(tag);
  await t.ensureVisible(from);
  await t.tap(from);
  await t.pump();
  await t.ensureVisible(to);
  await t.tap(to);
  await t.pumpAndSettle();
  return false;
}

/// 连续答错两次后：出现「回到学习」提示，点按钮调一次回调，页面还在，可以接着玩（C-IN-284）。
Future<void> _expectBackToLearn(
  WidgetTester t,
  String id,
  List<int> backs,
) async {
  expect(
    find.byKey(const Key('game-step-down-hint')),
    findsOneWidget,
    reason: '$id 连错两次应出现回到学习',
  );
  await _tapKey(t, 'game-back-to-learn');
  expect(backs.length, 1, reason: '$id 点回到学习应调一次回调');
  backs.clear();
}

void main() {
  for (final e in _sizes.entries) {
    group('玩到结算 · ${e.key}', () {
      testWidgets('倒水分类：全部关卡', (t) async {
        await _size(t, e.value);
        final files = Directory('assets/rj/g9a/data')
            .listSync()
            .whereType<File>()
            .where((f) => f.path.contains('chemistry_pour_sort'))
            .toList();
        final seen = <String>{};
        final backs = <int>[];
        var n = 0;
        final noWrong = <String>[];
        for (final f in files) {
          for (final l in parsePourLevels(f.readAsStringSync())) {
            if (l.mode != 'sort' && l.mode != '') continue;
            if (!seen.add(l.id)) continue;
            await t.pumpWidget(
              MaterialApp(
                home: PourSortPage(
                  key: ValueKey(l.id),
                  onBackToLearn: () => backs.add(1),
                  scoring: ChemistryScoring(userId: UserId('u')),
                  level: l,
                ),
              ),
            );
            final first = l.items.first;
            final bads = l.bottles.where((b) => b.id != first.bottleId);
            if (bads.isEmpty) {
              noWrong.add(l.id);
            } else {
              await _tapKey(t, 'ps-item-${first.id}');
              await _tapKey(t, 'ps-bottle-${bads.first.id}');
              expect(
                find.byKey(const Key('ps-note')),
                findsOneWidget,
                reason: '${l.id} 倒错后应有讲解',
              );
              await _tapKey(t, 'ps-item-${first.id}');
              await _tapKey(t, 'ps-bottle-${bads.first.id}');
              await _expectBackToLearn(t, l.id, backs);
            }
            for (final i in l.items) {
              await _tapKey(t, 'ps-item-${i.id}');
              await _tapKey(t, 'ps-bottle-${i.bottleId}');
            }
            await t.pumpAndSettle();
            expect(
              find.byKey(const Key('chem-settlement')),
              findsOneWidget,
              reason: '${l.id} 应走到结算',
            );
            n++;
          }
        }
        // ignore: avoid_print
        print('倒水分类 $n 关走到结算；无法故意倒错的关：$noWrong');
        expect(n, greaterThan(50));
      });

      testWidgets('拖拽搭建（装置/分子等）：真拖拽，全部题', (t) async {
        await _size(t, e.value);
        final specs = parseBuildRunSpecs(_file('chemistry_build_run.json'));
        final qs = <BuildQuestion>[];
        for (final f
            in Directory('assets/rj/g9a/data')
                .listSync()
                .whereType<File>()
                .where((f) => f.path.endsWith('_build.json'))) {
          try {
            qs.addAll(parseBuildQuestions(f.readAsStringSync()));
          } catch (_) {}
        }
        expect(qs.length, greaterThan(10));
        var n = 0;
        final needTap = <String>[];
        for (final q in qs) {
          final run = specs[buildRunKey(q)];
          final scoring = ChemistryScoring(userId: UserId('u'));
          await t.pumpWidget(
            MaterialApp(
              home: run != null
                  ? BuildRunPage(
                      key: ValueKey(q.id + q.title),
                      scoring: scoring,
                      question: q,
                      run: run,
                    )
                  : BuildPage(
                      key: ValueKey(q.id + q.title),
                      scoring: scoring,
                      question: q,
                    ),
            ),
          );
          await t.pump();
          if (find.text('我读完了').evaluate().isNotEmpty) {
            await _tapText(t, '我读完了');
          }
          Future<void> drag(String slot, String part) async {
            final pf = find.byKey(ValueKey('part-$part'));
            final sf = find.byKey(ValueKey('slot-$slot'));
            expect(pf, findsOneWidget, reason: '${q.title} 找不到零件 $part');
            expect(sf, findsOneWidget, reason: '${q.title} 找不到槽 $slot');
            final h = t.view.physicalSize.height;
            bool onScreen(Finder f) {
              final r = t.getRect(f);
              return r.top >= 0 && r.bottom <= h;
            }

            await t.ensureVisible(pf);
            await t.pump();
            if (!onScreen(sf)) {
              await t.ensureVisible(sf);
              await t.pump();
            }
            // 顶部有固定的标题和「学练闯」条（约 100px 高），槽被它盖住就放不下去：
            // 像真人一样把页面往下拉，让槽落到固定条下面。
            final slotTop = t.getRect(sf).top;
            if (slotTop < 110) {
              final sc = t.state<ScrollableState>(
                find.byType(Scrollable).first,
              );
              sc.position.jumpTo(sc.position.pixels - (110 - slotTop));
              await t.pump();
            }
            if (onScreen(pf) && onScreen(sf)) {
              final g = await t.startGesture(t.getCenter(pf));
              await t.pump(const Duration(milliseconds: 50));
              final to = t.getCenter(sf);
              final fr = t.getCenter(pf);
              for (var i = 1; i <= 8; i++) {
                await g.moveTo(Offset.lerp(fr, to, i / 8)!);
                await t.pump(const Duration(milliseconds: 30));
              }
              await g.up();
              await t.pump();
            } else {
              // 零件和槽无法同屏：手指拖不到，用「先点零件、再点槽」的点选方式放。
              needTap.add('${q.title}：$part→$slot');
              await t.ensureVisible(pf);
              await t.tap(pf);
              await t.pump();
              await t.ensureVisible(sf);
              await t.tap(sf);
              await t.pump();
            }
          }

          // 先故意放错第一个槽（另一个零件），再清空改对。
          final first = q.solution.entries.first;
          final other = q.parts.firstWhere((p) => p.id != first.value);
          await drag(first.key, other.id);
          if (find.text('清空').evaluate().isNotEmpty) {
            await _tapText(t, '清空');
            await t.pumpAndSettle();
          }
          for (final en in q.solution.entries) {
            await drag(en.key, en.value);
          }
          if (run != null) {
            await _tapText(t, '试运行');
            expect(
              find.textContaining('装置运行正常'),
              findsOneWidget,
              reason: '${q.title} 装对后应运行成功',
            );
            await t.ensureVisible(find.byKey(const Key('run-to-settlement')));
            await t.tap(find.byKey(const Key('run-to-settlement')));
          } else {
            await _tapText(t, '检查');
            await t.pump();
            final go = find.byKey(const Key('build-to-settlement'));
            if (go.evaluate().isNotEmpty) {
              await t.ensureVisible(go);
              await t.tap(go);
            }
          }
          await t.pumpAndSettle();
          expect(
            find.byKey(const Key('chem-settlement')),
            findsOneWidget,
            reason: '${q.title} 应走到结算',
          );
          n++;
        }
        // ignore: avoid_print
        print('拖拽搭建 $n 题走到结算；零件与槽不能同屏、只能点选的：${needTap.length} 处 $needTap');
      });

      testWidgets('实验配方：全部配方，操作卡真拖拽到台面', (t) async {
        await _size(t, e.value);
        final recipes = parseRecipes(_file('recipes.json'));
        expect(recipes, isNotEmpty);
        final needTap = <String>[];
        final offFinish = <String>[];
        var dragged = 0;
        for (final r in recipes) {
          final p = ChallengeProgress(
            storage: InMemoryProgressStorage(),
            userId: UserId('u-play-${r.lessonShortId}'),
          );
          await t.pumpWidget(
            MaterialApp(
              home: RecipePage(
                key: ValueKey(r.lessonShortId),
                recipe: r,
                progress: p,
              ),
            ),
          );
          await t.tap(find.byKey(const Key('recipe-tier-basic')));
          await t.pumpAndSettle();
          Future<void> op(String card, String zone) async {
            final ok = await _realDrag(
              t,
              find.byKey(Key('recipe-card-$card')),
              find.byKey(Key('recipe-zone-$zone')),
              needTap,
              '${r.lessonShortId} $card→$zone',
            );
            if (ok) dragged++;
          }

          // 第 1 步先故意放错（干扰卡），应只提示、不前进、不扣分。
          final s0 = r.steps.first;
          if (s0.handsOn && s0.decoys.isNotEmpty && s0.ops.isNotEmpty) {
            await op(s0.decoys.first.label, s0.ops.first.zone);
            expect(
              find.byKey(const Key('recipe-nudge')),
              findsOneWidget,
              reason: '${r.lessonShortId} 放错后应有提示',
            );
          }
          for (final st in r.steps) {
            if (st.handsOn) {
              for (final o in st.ops) {
                await op(o.card, o.zone);
              }
            } else {
              await t.ensureVisible(find.text(st.correct));
              await t.tap(find.text(st.correct));
              await t.pumpAndSettle();
            }
          }
          final fin = find.byKey(const Key('recipe-finish'));
          // 宽屏台面放大后，「看总结」在首屏下方：像真人一样往下滚到它。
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
            await t.pump();
            final rr = t.getRect(fin);
            if (rr.bottom > t.view.physicalSize.height) {
              offFinish.add(
                '${r.lessonShortId}（看总结按钮底边 y=${rr.bottom.round()}，屏高 ${t.view.physicalSize.height.round()}）',
              );
            }
            await t.tap(fin);
            await t.pumpAndSettle();
          }
          expect(
            find.byKey(const Key('chem-settlement')),
            findsOneWidget,
            reason: '${r.lessonShortId} 应走到结算',
          );
        }
        // ignore: avoid_print
        print(
          '实验配方 ${recipes.length} 个，真拖拽 $dragged 次；放不进同一屏改点选 ${needTap.length} 次 $needTap；看总结按钮够不着 $offFinish',
        );
      });

      testWidgets('分类篮（含仪器归位）：全部题，卡片真拖到篮子', (t) async {
        await _size(t, e.value);
        final qs = parseBasketQuestions(_file('chemistry_basket.json'));
        expect(qs.length, greaterThan(5));
        final needTap = <String>[];
        final backs = <int>[];
        for (final q in qs) {
          await t.pumpWidget(
            MaterialApp(
              home: BasketPage(
                key: ValueKey(q.id),
                onBackToLearn: () => backs.add(1),
                scoring: ChemistryScoring(userId: UserId('u')),
                question: q,
              ),
            ),
          );
          await t.pump();
          if (find.text('我读完了').evaluate().isNotEmpty) {
            await _tapText(t, '我读完了');
          }
          final group = q.items.take(q.groupSize).toList();
          Future<void> put(String item, String basket) => _realDrag(
            t,
            find.byKey(Key('basket-card-$item')),
            find.byKey(Key('basket-$basket')),
            needTap,
            '${q.id} $item→$basket',
          );
          // 先故意放错第一张，应出现判据提示、卡仍在。
          final wrong = q.baskets.firstWhere(
            (b) => b.id != group.first.basketId,
          );
          await put(group.first.id, wrong.id);
          expect(
            find.byKey(const Key('basket-hint')),
            findsOneWidget,
            reason: '${q.id} 放错后应有提示',
          );
          await put(group.first.id, wrong.id);
          await _expectBackToLearn(t, q.id, backs);
          for (final i in group) {
            await put(i.id, i.basketId);
          }
          await t.pumpAndSettle();
          expect(
            find.byKey(const Key('chem-settlement')),
            findsOneWidget,
            reason: '${q.id} 应走到结算',
          );
        }
        // ignore: avoid_print
        print('分类篮 ${qs.length} 题；放不进同一屏改点选 ${needTap.length} 次 $needTap');
        expect(needTap, isEmpty, reason: '篮子与卡片应能同屏拖放');
      });

      testWidgets('粒子台·配平：5 个方程式点 + 配平，先少放一个看提示', (t) async {
        await _size(t, e.value);
        final tasks = parseParticleTasks(
          _file('chemistry_particle_tasks.json'),
        );
        const solutions = <String, Map<String, int>>{
          'particle-u05-water': {'h2': 2, 'o2': 1, 'h2o': 2},
          'particle-u05-mg': {'mg': 2, 'o2': 1, 'mgo': 2},
          'particle-u05-p': {'p': 4, 'o2': 5, 'p2o5': 2},
          'particle-u05-electrolysis': {'h2o': 2, 'h2': 2, 'o2': 1},
          'particle-u05-fe': {'fe': 3, 'o2': 2, 'fe3o4': 1},
        };
        for (final en in solutions.entries) {
          final task = tasks.firstWhere((x) => x.id == en.key);
          await t.pumpWidget(
            MaterialApp(
              home: ParticleBenchPage(
                key: ValueKey(en.key),
                scoring: ChemistryScoring(userId: UserId('u')),
                task: task,
              ),
            ),
          );
          await t.pump();
          Future<void> plus(String id, int n) async {
            for (var i = 0; i < n; i++) {
              final f = find.byKey(Key('particle-plus-$id'));
              await t.ensureVisible(f);
              await t.tap(f);
              await t.pump();
            }
          }

          Future<void> check() async {
            await t.ensureVisible(find.text('检查'));
            await t.tap(find.text('检查'));
            await t.pump();
          }

          // 先每种各放 1 个（除非标准答案就是全 1），检查应给方向提示、不过关。
          for (final k in en.value.keys) {
            await plus(k, 1);
          }
          if (en.value.values.any((v) => v != 1)) {
            await check();
            expect(
              find.byKey(const Key('particle-hint')),
              findsOneWidget,
              reason: '${en.key} 配错后应有提示',
            );
          }
          for (final x in en.value.entries) {
            await plus(x.key, x.value - 1);
          }
          await check();
          await t.pumpAndSettle();
          expect(
            find.byKey(const Key('chem-settlement')),
            findsOneWidget,
            reason: '${en.key} 应走到结算',
          );
        }
      });

      testWidgets('粒子台·搭原子/离子/比例：按规则数出个数，先多放一个看提示', (t) async {
        await _size(t, e.value);
        final tasks = parseParticleTasks(_file('chemistry_particle_tasks.json'))
            .where((x) => x.id.startsWith('atom-'));
        expect(tasks.length, greaterThanOrEqualTo(8));
        for (final task in tasks) {
          await t.pumpWidget(
            MaterialApp(
              home: ParticleBenchPage(
                key: ValueKey(task.id),
                scoring: ChemistryScoring(userId: UserId('u')),
                task: task,
              ),
            ),
          );
          await t.pump();
          if (find.text('我读完了').evaluate().isNotEmpty) {
            await _tapText(t, '我读完了');
          }
          final want = <String, int>{};
          for (final r in task.rules) {
            if (r.type == 'count_equals') {
              want[r.args['particle']! as String] = r.args['count']! as int;
            } else if (r.type == 'ratio') {
              want[r.args['a']! as String] = r.args['ra']! as int;
              want[r.args['b']! as String] = r.args['rb']! as int;
            }
          }
          expect(want, isNotEmpty, reason: '${task.id} 无法从规则得到目标个数');
          Future<void> plus(String id, int n) async {
            for (var i = 0; i < n; i++) {
              final f = find.byKey(Key('particle-plus-$id'));
              await t.ensureVisible(f);
              await t.tap(f);
              await t.pump();
            }
          }

          Future<void> check() async {
            await t.ensureVisible(find.text('检查'));
            await t.tap(find.text('检查'));
            await t.pump();
          }

          // 先只放 1 个质子/第一种粒子并检查：应给提示、不过关。
          if (want.values.any((v) => v > 1)) {
            await plus(want.keys.first, 1);
            await check();
            expect(
              find.byKey(const Key('particle-hint')),
              findsWidgets,
              reason: '${task.id} 没搭对时应有提示',
            );
            await plus(want.keys.first, want.values.first - 1);
          } else {
            await plus(want.keys.first, 1);
          }
          for (final x in want.entries.skip(1)) {
            await plus(x.key, x.value);
          }
          await check();
          await t.pumpAndSettle();
          expect(
            find.byKey(const Key('chem-settlement')),
            findsOneWidget,
            reason: '${task.id} 应走到结算',
          );
        }
      });

      testWidgets('化合价积木：8 个化学式，点 +/− 配到天平放平', (t) async {
        await _size(t, e.value);
        final lv = parseValenceLevel(_file('chemistry_valence_build.json'));
        expect(lv.items.length, greaterThanOrEqualTo(8));
        await t.pumpWidget(
          MaterialApp(
            home: ValenceBuildPage(
              scoring: ChemistryScoring(userId: UserId('u')),
              level: lv,
            ),
          ),
        );
        await t.pump();
        Future<void> tapKey(String k, int n) async {
          for (var i = 0; i < n; i++) {
            final f = find.byKey(Key(k));
            await t.ensureVisible(f);
            await t.tap(f);
            await t.pump();
          }
        }

        bool nextOn() =>
            t
                .widget<FilledButton>(find.byKey(const Key('val-next')))
                .onPressed !=
            null;
        int gcd(int a, int b) => b == 0 ? a : gcd(b, a % b);
        for (final it in lv.items) {
          final l = it.pos.v * it.neg.v ~/ gcd(it.pos.v, it.neg.v);
          final a = l ~/ it.pos.v, b = l ~/ it.neg.v;
          await tapKey('val-pos-minus', 12);
          await tapKey('val-neg-minus', 12);
          // 下限是 1：先把正价一边调多，天平不平，不能下一题（a>1 才测）。
          await tapKey('val-pos-plus', a);
          if (a > 1) {
            expect(nextOn(), isFalse, reason: '${it.id} 只调一边不该能下一题');
          }
          await tapKey('val-pos-minus', a);
          await tapKey('val-pos-plus', a - 1);
          await tapKey('val-neg-plus', b - 1);
          if (!nextOn()) {
            await tapKey('val-pos-plus', 1);
            await tapKey('val-neg-plus', 1);
          }
          expect(nextOn(), isTrue, reason: '${it.id} 配平后应能下一题');
          expect(
            find.text(it.formula),
            findsWidgets,
            reason: '${it.id} 应显示 ${it.formula}',
          );
          await tapKey('val-next', 1);
        }
        await t.pumpAndSettle();
        expect(
          find.byKey(const Key('chem-settlement')),
          findsOneWidget,
          reason: '化合价积木应走到结算',
        );
      });

      testWidgets('步骤排序：全部题（点选换位）', (t) async {
        await _size(t, e.value);
        final qs = <SortQuestion>[
          for (final f in [
            'chemistry_unit2_sort.json',
            'chemistry_more_sort.json',
          ])
            ...parseSortQuestions(_file(f)),
        ];
        expect(qs.length, greaterThan(5));
        for (final q in qs) {
          await t.pumpWidget(
            MaterialApp(
              home: SortPage(
                key: ValueKey(q.id + q.title),
                scoring: ChemistryScoring(userId: UserId('u')),
                question: q,
              ),
            ),
          );
          await t.pump();
          if (find.text('我读完了').evaluate().isNotEmpty) {
            await _tapText(t, '我读完了');
          }
          await t.pumpAndSettle();
          final label = {for (final i in q.items) i.id: i.label};
          Future<void> arrange(List<String> ids) async {
            for (var i = 0; i < ids.length; i++) {
              final ys = <String, double>{};
              for (final id in ids) {
                expect(
                  find.text(label[id]!),
                  findsOneWidget,
                  reason: '${q.title} 找不到步骤「${label[id]}」',
                );
                await t.ensureVisible(find.text(label[id]!));
                await t.pump();
                ys[id] = t.getCenter(find.text(label[id]!)).dy;
              }
              final cur = ids.toList()
                ..sort((a, b) => ys[a]!.compareTo(ys[b]!));
              if (cur.indexOf(ids[i]) != i) {
                await _tapText(t, label[ids[i]]!);
                await _tapText(t, label[cur[i]]!);
              }
            }
          }

          // 先故意把前两步对调检查一次，应指出不在位。
          final wrong = [...q.expectedOrder];
          final tmp = wrong[0];
          wrong[0] = wrong[1];
          wrong[1] = tmp;
          await arrange(wrong);
          await _tapText(t, '检查');
          expect(
            find.textContaining('不在位'),
            findsWidgets,
            reason: '${q.title} 排错后应指出不在位',
          );
          if (find.text('我知道了').evaluate().isNotEmpty) {
            await _tapText(t, '我知道了');
            await t.pumpAndSettle();
          }
          await arrange(q.expectedOrder);
          await _tapText(t, '检查');
          await t.pumpAndSettle();
          expect(
            find.byKey(const Key('chem-settlement')),
            findsOneWidget,
            reason: '${q.title} 应走到结算',
          );
        }
      });

      testWidgets('三合一消除：全部关卡', (t) async {
        await _size(t, e.value);
        final lv = parseTripleLevels(_file('chemistry_triple_match.json'));
        final backs = <int>[];
        for (final l in lv) {
          await t.pumpWidget(
            MaterialApp(
              home: TripleMatchPage(
                key: ValueKey(l.id),
                onBackToLearn: () => backs.add(1),
                scoring: ChemistryScoring(userId: UserId('u')),
                level: l,
              ),
            ),
          );
          final g = l.groups;
          await _tapKey(t, 'tm-card-${g[0].id}-name');
          await _tapKey(t, 'tm-card-${g[0].id}-symbol');
          await _tapKey(t, 'tm-card-${g[1].id}-picture');
          expect(
            find.byKey(const Key('tm-note')),
            findsOneWidget,
            reason: '${l.id} 凑错后应有提示',
          );
          await _tapKey(t, 'tm-card-${g[0].id}-name');
          await _tapKey(t, 'tm-card-${g[0].id}-symbol');
          await _tapKey(t, 'tm-card-${g[1].id}-picture');
          await _expectBackToLearn(t, l.id, backs);
          for (final x in g) {
            for (final k in ['name', 'symbol', 'picture']) {
              await _tapKey(t, 'tm-card-${x.id}-$k');
            }
          }
          expect(
            find.byKey(const Key('chem-settlement')),
            findsOneWidget,
            reason: '${l.id} 应走到结算',
          );
        }
      });

      testWidgets('碎片拼词：全部关卡', (t) async {
        await _size(t, e.value);
        final lv = parseFragmentLevels(_file('chemistry_fragment_words.json'));
        final backs = <int>[];
        for (final l in lv) {
          await t.pumpWidget(
            MaterialApp(
              home: FragmentWordsPage(
                key: ValueKey(l.id),
                onBackToLearn: () => backs.add(1),
                scoring: ChemistryScoring(userId: UserId('u')),
                level: l,
              ),
            ),
          );
          final pool = l.pool;
          Future<void> spell(List<String> seq) async {
            final used = <int>{};
            for (final f in seq) {
              final i = [
                for (var k = 0; k < pool.length; k++)
                  if (pool[k] == f && !used.contains(k)) k,
              ].first;
              used.add(i);
              await _tapKey(t, 'fw-frag-$i');
            }
          }

          final a0 = l.targets.first.answer;
          final wrong = a0.length > 1 && a0.reversed.join() != a0.join()
              ? a0.reversed.toList()
              : null;
          if (wrong != null) {
            await spell(wrong);
            expect(
              find.byKey(const Key('fw-note')),
              findsOneWidget,
              reason: '${l.id} 拼错后应有提示',
            );
            await spell(wrong);
            await _expectBackToLearn(t, l.id, backs);
          }
          for (final tg in l.targets) {
            await _tapKey(t, 'fw-target-${tg.id}');
            await spell(tg.answer);
          }
          expect(
            find.byKey(const Key('chem-settlement')),
            findsOneWidget,
            reason: '${l.id} 应走到结算',
          );
        }
      });
    });
  }
}
