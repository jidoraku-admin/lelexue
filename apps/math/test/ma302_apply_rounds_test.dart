// MA-302（总监中事，2026-12-30）：应用挑战（含闯）一局最多 10 题，每个知识点一局最多 3 题；
// 超出的分到后面的局，各局轮流覆盖，本课每个知识点都练到；进度和累计成绩保存，全部局做完才评星。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/apply_rounds.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_loader.dart';
import 'package:lelexue_math/units/lesson_progress.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';

const _g = 'assets/pep/g3a';

String _read(String f) => File(f).readAsStringSync();

/// 目录里全部课：(单元, 课, 知识点编号集合)。
List<(int, int, Set<String>)> _lessons() {
  final cat = jsonDecode(_read('$_g/catalog.json')) as Map<String, dynamic>;
  return [
    for (final u in cat['units'] as List)
      for (final l in (u as Map)['lessons'] as List)
        (
          u['no'] as int,
          (l as Map)['no'] as int,
          {
            for (final k in l['kps'] as List)
              'math.g3.v1.u${(u['no'] as int).toString().padLeft(2, '0')}.$k',
          },
        ),
  ];
}

List<Unit01Item> _applyOf(int unit, Set<String> kps) {
  final spec = unitSpecFor(unit)!;
  return parseUnit01Items(
    filterItemsByKnowledgePoints(_read(spec.applyDataFile!), kps),
    allowedGames: spec.allowedGames,
  );
}

void main() {
  test('数据：40 课分局后每局≤10 题、每点每局≤3 题，题一道不丢不重，每个知识点都练到，分法固定', () {
    final lessons = _lessons();
    expect(lessons, hasLength(40));
    var maxRounds = 0;
    for (final (u, l, kps) in lessons) {
      final items = _applyOf(u, kps);
      final rounds = planApplyRounds(items);
      final tag = 'u${u}l$l';
      if (items.isEmpty) {
        expect(rounds, isEmpty, reason: tag);
        continue;
      }
      for (final r in rounds) {
        expect(r.length, lessThanOrEqualTo(10), reason: '$tag 一局≤10 题');
        expect(r, isNotEmpty, reason: tag);
        final per = <String, int>{};
        for (final i in r) {
          per[i.kpId] = (per[i.kpId] ?? 0) + 1;
        }
        for (final e in per.entries) {
          expect(e.value, lessThanOrEqualTo(3), reason: '$tag ${e.key} 一局≤3 题');
        }
      }
      final flat = [for (final r in rounds) ...r.map((i) => i.itemId)];
      expect(flat.toSet(), items.map((i) => i.itemId).toSet(), reason: '$tag 一道不丢');
      expect(flat.length, items.length, reason: '$tag 一道不重');
      final kpsWithItems = items.map((i) => i.kpId).toSet();
      expect({for (final r in rounds) ...r.map((i) => i.kpId)}, kpsWithItems,
          reason: '$tag 每个知识点都练到');
      // 同一份题永远同一种分法。
      final again = planApplyRounds(items);
      expect([for (final r in again) r.map((i) => i.itemId).toList()],
          [for (final r in rounds) r.map((i) => i.itemId).toList()],
          reason: '$tag 分法固定');
      if (rounds.length > maxRounds) maxRounds = rounds.length;
    }
    expect(maxRounds, greaterThan(1));
  });

  test('数据：u3l2、u3l5、u7l1 这类大课：知识点不少于局数地轮流出现', () {
    for (final (u, l) in [(3, 2), (3, 5), (7, 1)]) {
      final kps = _lessons().firstWhere((e) => e.$1 == u && e.$2 == l).$3;
      final items = _applyOf(u, kps);
      final rounds = planApplyRounds(items);
      expect(rounds.length, greaterThan(1), reason: 'u${u}l$l 应分成多局');
      // 第一局就覆盖尽量多的知识点（至少 min(点数,4) 个），不会一局全是同一个点。
      final points = items.map((i) => i.kpId).toSet().length;
      final first = rounds.first.map((i) => i.kpId).toSet().length;
      expect(first, greaterThanOrEqualTo(points < 4 ? points : 4));
    }
  });

  // 用 u3l2（27 题）做组件测试。
  const unit = 3;
  const lesson = 2;
  late Set<String> kps;
  late List<Unit01Item> items;
  late List<List<Unit01Item>> rounds;

  setUp(() {
    mathAutoAdvanceDelay = null;
    kps = _lessons().firstWhere((e) => e.$1 == unit && e.$2 == lesson).$3;
    items = _applyOf(unit, kps);
    rounds = planApplyRounds(items);
  });
  tearDown(() => mathAutoAdvanceDelay = const Duration(milliseconds: 1200));

  Widget app({
    int index = 0,
    int carryC = 0,
    int carryT = 0,
    List<int>? positions,
    List<(int, int)>? carries,
    List<bool>? settled,
  }) => MaterialApp(
    home: Scaffold(
      body: Unit01Loader(
        unitNo: unit,
        applyOnly: true,
        loadAsset: (f) async =>
            filterItemsByKnowledgePoints(_read(f), kps),
        initialIndex: index,
        initialApplyCorrect: carryC,
        initialApplyTotal: carryT,
        onPositionChanged: positions?.add,
        onApplyCarryChanged: (c, t) => carries?.add((c, t)),
        onSettled: (apply) => settled?.add(apply),
      ),
    ),
  );

  /// 当前显示的是本局第几题（从进度文字读，题干有重复时不能按题干找题）。
  Unit01Item current(WidgetTester t, int round) {
    final label = (t.widget(find.byKey(const Key('item-progress'))) as Text).data!;
    final n = int.parse(RegExp(r'第 (\d+) /').firstMatch(label)!.group(1)!);
    return rounds[round][n - 1];
  }

  /// 答完当前一局：[wrongEvery] > 0 时每隔几题故意答错一题（答错后点「下一题」跳过）。
  Future<void> playRound(WidgetTester t, int round, {int wrongEvery = 0}) async {
    final tried = <int>{};
    while (find.byKey(const Key('prompt')).evaluate().isNotEmpty) {
      final it = current(t, round);
      final k = rounds[round].indexOf(it);
      // 第 3、6、9…题（每 wrongEvery 题的最后一题）第一次先答错，答错后再答对才前进。
      final wrong = wrongEvery > 0 && (k + 1) % wrongEvery == 0 && tried.add(k);
      if (it.isFill) {
        for (var b = 0; b < it.blanks!.length; b++) {
          await t.enterText(
            find.byKey(Key('fill-$b')),
            wrong ? '999' : it.blanks![b],
          );
        }
        await t.pump();
        await t.tap(find.byKey(const Key('fill-submit')));
      } else {
        final opt = wrong
            ? it.distractors.firstWhere((d) => d != it.answer)
            : it.answer;
        await t.ensureVisible(find.byKey(Key('option-$opt')));
        await t.tap(find.byKey(Key('option-$opt')));
      }
      await t.pumpAndSettle();
      final next = find.byKey(const Key('math-next-item'));
      if (next.evaluate().isNotEmpty) {
        await t.ensureVisible(next);
        await t.tap(next);
        await t.pumpAndSettle();
      }
    }
  }

  testWidgets('一局只有 ≤10 题、每点≤3 题，进度显示局数', (t) async {
    t.view.physicalSize = const Size(1280, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    final label = (t.widget(find.byKey(const Key('item-progress'))) as Text).data!;
    final m = RegExp(r'第 1 / (\d+) 题（第 1 / (\d+) 局）').firstMatch(label);
    expect(m, isNotNull, reason: label);
    expect(int.parse(m!.group(1)!), rounds.first.length);
    expect(int.parse(m.group(1)!), lessThanOrEqualTo(10));
    expect(int.parse(m.group(2)!), rounds.length);
    expect(rounds.length, greaterThan(1));
  });

  testWidgets('一局做完先看本局成绩，点「下一局」继续；全部局做完才评星并通知「做完」', (t) async {
    t.view.physicalSize = const Size(1280, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final settled = <bool>[];
    await t.pumpWidget(app(settled: settled));
    await t.pumpAndSettle();
    for (var r = 0; r < rounds.length - 1; r++) {
      await playRound(t, r);
      expect(find.byKey(const Key('apply-round-title')), findsOneWidget);
      expect(
        (t.widget(find.byKey(const Key('apply-round-title'))) as Text).data,
        '第 ${r + 1} 局 / 共 ${rounds.length} 局做完啦',
      );
      expect(
        (t.widget(find.byKey(const Key('apply-round-score'))) as Text).data,
        '这一局答对 ${rounds[r].length} / ${rounds[r].length} 题',
      );
      expect(settled, isEmpty, reason: '没做完所有局不评星、不点亮');
      await t.ensureVisible(find.byKey(const Key('apply-next-round')));
      await t.tap(find.byKey(const Key('apply-next-round')));
      await t.pumpAndSettle();
    }
    await playRound(t, rounds.length - 1);
    expect(find.byKey(const Key('apply-round-title')), findsNothing);
    expect(
      (t.widget(find.byKey(const Key('apply-summary'))) as Text).data,
      '应用题 ${rounds.length} 局全部做完，答对 ${items.length} / ${items.length} 题',
    );
    expect(settled, [true], reason: '全部局做完才通知一次');
  });

  testWidgets('中途退出再进入：回到未完成的局，累计成绩不丢，总星按全部局合计', (t) async {
    t.view.physicalSize = const Size(1280, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final positions = <int>[];
    final carries = <(int, int)>[];
    await t.pumpWidget(app(positions: positions, carries: carries));
    await t.pumpAndSettle();
    // 第 1 局：每 3 题错 1 题；然后点「下一局」进第 2 局，答 2 题后“退出”。
    await playRound(t, 0, wrongEvery: 3);
    final r0 = rounds.first.length;
    final wrong0 = r0 ~/ 3;
    await t.ensureVisible(find.byKey(const Key('apply-next-round')));
    await t.tap(find.byKey(const Key('apply-next-round')));
    await t.pumpAndSettle();
    for (var k = 0; k < 2; k++) {
      final it = current(t, 1);
      await t.ensureVisible(find.byKey(Key('option-${it.answer}')));
      await t.tap(find.byKey(Key('option-${it.answer}')));
      await t.pumpAndSettle();
      final next = find.byKey(const Key('math-next-item'));
      await t.ensureVisible(next);
      await t.tap(next);
      await t.pumpAndSettle();
    }
    expect(positions.last, r0 + 2, reason: '位置是全部局拼起来的序号');
    expect(carries.last, (r0 - wrong0 + 2, r0 + 2), reason: '累计成绩随位置保存');
    final savedPos = positions.last;
    final saved = carries.last;
    // 重新进入：回到第 2 局的第 3 题，累计成绩带回。
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(app(
      index: savedPos,
      carryC: saved.$1,
      carryT: saved.$2,
      positions: positions,
      carries: carries,
    ));
    await t.pumpAndSettle();
    final label = (t.widget(find.byKey(const Key('item-progress'))) as Text).data!;
    expect(label, contains('第 3 / ${rounds[1].length} 题（第 2 / ${rounds.length} 局）'));
    // 做完剩下所有局（全对），最终累计：作答总数＝全部题数；答对＝全部题数−第 1 局错的题数。
    await playRound(t, 1);
    for (var r = 2; r < rounds.length; r++) {
      await t.ensureVisible(find.byKey(const Key('apply-next-round')));
      await t.tap(find.byKey(const Key('apply-next-round')));
      await t.pumpAndSettle();
      await playRound(t, r);
    }
    expect(find.byKey(const Key('apply-summary')), findsOneWidget,
        reason: '全部局完成后出总结算');
    expect(
      (t.widget(find.byKey(const Key('apply-summary'))) as Text).data,
      '应用题 ${rounds.length} 局全部做完，答对 ${items.length - wrong0} / ${items.length} 题',
    );
    expect(positions.last, 0, reason: '全部做完回到 0');
    expect(carries.last, (0, 0));
  });
}
