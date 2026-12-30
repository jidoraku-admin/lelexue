// MA-198「量具房」：条块搭长度同一课里各题换玩法（拼量/先估后量/换条/比长短/限块数）。
// 覆盖：数据校验（每组 ≥4 种 mode、限块可达、换条规则）、五种玩法各一题完整玩到过、
// 360×640 与 390×844 两屏宽、读屏语义点按、整组走到结算页。
import 'dart:convert';
import 'dart:io';

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/length_judge.dart';
import 'package:lelexue_math/build/length_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_pages.dart';
import 'package:lelexue_math/units/lesson_progress.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxButton, LxTheme;

const _path = 'assets/pep/g3a/data/math-g3-unit03-build-items.json';
const _sizes = [Size(390, 844), Size(360, 640)];

List<LengthItem> _all() => parseLengthItems(File(_path).readAsStringSync());

LengthItem _byMode(LengthMode m, {String? kp}) => _all().firstWhere(
  (i) => i.mode == m && (kp == null || i.knowledgePointId.endsWith(kp)),
);

Future<void> _pump(WidgetTester t, Size size, List<LengthItem> items) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: LxTheme.theme(),
      home: Scaffold(
        body: LengthPracticePage(items: items, tracker: MasteryTracker()),
      ),
    ),
  );
  await t.pump();
}

Future<void> _tap(WidgetTester t, String key) async {
  final f = find.byKey(Key(key));
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pump();
}

/// 像读屏那样点：直接对语义节点发 tap 动作，没有任何指针事件。
Future<void> _semTap(WidgetTester t, String key) async {
  final node = t.getSemantics(find.byKey(Key(key)));
  // ignore: deprecated_member_use
  t.binding.pipelineOwner.semanticsOwner!.performAction(
    node.id,
    SemanticsAction.tap,
  );
  await t.pump();
}

/// 屏内：检查/清空按钮（固定在底栏）完整可见，没有被挡到屏外。
void _actionsOnScreen(WidgetTester t, Size size) {
  final screen = Offset.zero & size;
  for (final k in ['length-check', 'length-clear']) {
    final r = t.getRect(find.byKey(Key(k)));
    expect(screen.contains(r.center), isTrue, reason: '$k 在屏外 $r');
    expect(r.bottom, lessThanOrEqualTo(size.height), reason: k);
  }
}

/// 把 [item] 按自己的玩法玩到过。
Future<void> _solve(WidgetTester t, LengthItem item) async {
  Future<void> build(int mm, List<String> units) async {
    var rest = mm;
    for (final u
        in units.toList()
          ..sort((a, b) => lengthUnitMm[b]!.compareTo(lengthUnitMm[a]!))) {
      final n = rest ~/ lengthUnitMm[u]!;
      rest %= lengthUnitMm[u]!;
      for (var i = 0; i < n; i++) {
        await _tap(t, 'length-add-$u');
      }
    }
  }

  switch (item.mode) {
    case LengthMode.measure:
    case LengthMode.limit:
      await build(item.targetMm, item.allowedUnits);
      await _tap(t, 'length-check');
    case LengthMode.estimate:
      await _tap(t, 'length-estimate-${item.estimateAnswer}');
      await build(item.targetMm, item.allowedUnits);
      await _tap(t, 'length-check');
    case LengthMode.exchange:
      // 先用托盘里的条块拼出起点，再按换条规则换。
      final rule = item.exchange.first;
      final from = rule.split('>')[0];
      final small = lengthUnitMm[from]! < lengthUnitMm[rule.split('>')[1]]!;
      for (var i = 0; i < (small ? 10 : 1); i++) {
        await _tap(t, 'length-add-$from');
      }
      await _tap(t, 'length-exchange-$rule');
      await _tap(t, 'length-check');
    case LengthMode.compare:
      await build(item.targetMm, item.allowedUnits);
      await _tap(t, 'length-check');
      await build(item.compareTarget!.mm, item.allowedUnits);
      await _tap(t, 'length-check');
      await _tap(t, item.longerIsFirst ? 'length-pick-a' : 'length-pick-b');
      await build(item.differenceMm, item.allowedUnits);
      await _tap(t, 'length-check');
  }
}

/// 正式入口里按钮字体族丢了会只剩数字（汉字不显示）：板上所有按钮里的字都要带共通字体。
void _expectButtonFonts(WidgetTester t) {
  final texts = find.descendant(
    of: find.byWidgetPredicate(
      (w) =>
          w is LxButton ||
          w is FilledButton ||
          w is TextButton ||
          w is OutlinedButton,
    ),
    matching: find.byType(Text),
  );
  expect(texts, findsWidgets);
  for (final e in texts.evaluate()) {
    final style = DefaultTextStyle.of(e).style.merge((e.widget as Text).style);
    expect(
      style.fontFamily,
      LxTheme.fontFamily,
      reason: '按钮文字「${(e.widget as Text).data}」没带共通中文字体',
    );
  }
}

void main() {
  group('数据与判定', () {
    test('每课一组（前 5 题）和「闯」那一组都覆盖至少 4 种 mode', () {
      final source = File(_path).readAsStringSync();
      var lessons = 0;
      for (final l in lessonsOfUnit(3)) {
        if (l.mainGame != 'length') continue;
        lessons++;
        final filtered = filterItemsByKnowledgePoints(source, l.kpIds);
        for (final src in [filtered, rotateForChallenge(filtered)]) {
          final items = parseLengthItems(src).take(5).toList();
          expect(items.length, 5, reason: '第 ${l.lessonNo} 课题数不足一组');
          expect(
            lengthModeCoverageProblem(items),
            isNull,
            reason: '第 ${l.lessonNo} 课',
          );
        }
      }
      expect(lessons, 2);
    });

    test('五种 mode 在数据里都出现过', () {
      expect(_all().map((i) => i.mode).toSet(), LengthMode.values.toSet());
    });

    test('limit：1 分米 2 厘米 5 毫米最多 8 块——8 块对；长度不对、块数超限都判错', () {
      final it = _byMode(LengthMode.limit, kp: 'k003');
      expect(it.maxPieces, 8);
      expect(
        judgeLength(it, ['dm', 'cm', 'cm', ...List.filled(5, 'mm')]).correct,
        isTrue,
      );
      expect(judgeLength(it, ['dm', 'cm', 'cm']).correct, isFalse);
      // 用 12 块 1 厘米条 + 5 个 1 毫米条凑 125：长度对，但超过 10 个槽位，一律判错且不算「超限」。
      final tooLong = [...List.filled(10, 'cm'), ...List.filled(5, 'mm')];
      expect(judgeLength(it, tooLong).correct, isFalse);
    });

    test('limit：长度对但块数超过上限 → 判错并标出 overLimit，文案说块数', () {
      const it = LengthItem(
        id: 'x',
        knowledgePointId: 'math.g3.v1.u03.k001',
        prompt: 'p',
        targetMm: 18,
        allowedUnits: ['mm', 'cm'],
        mode: LengthMode.limit,
        maxPieces: 9,
      );
      final ok = ['cm', ...List.filled(8, 'mm')]; // 9 块，刚好
      expect(judgeLength(it, ok).correct, isTrue);
      expect(judgeLength(it, ok).overLimit, isFalse);
      const tight = LengthItem(
        id: 'y',
        knowledgePointId: 'math.g3.v1.u03.k001',
        prompt: 'p',
        targetMm: 12,
        allowedUnits: ['mm', 'cm'],
        mode: LengthMode.limit,
        maxPieces: 3,
      );
      expect(judgeLength(tight, ['cm', 'mm', 'mm']).correct, isTrue);
      final over = judgeLength(tight, List.filled(12, 'mm').take(10).toList());
      expect(over.correct, isFalse);
      expect(over.overLimit, isFalse, reason: '10 毫米 ≠ 12 毫米，是长度不对');
      // 块数超限但长度对：上限 2 块，用了 3 块拼 12 毫米。
      expect(
        judgeTotal(
          ['cm', 'mm', 'mm'],
          12,
          ['mm', 'cm'],
          maxPieces: 2,
        ).overLimit,
        isTrue,
      );
      expect(
        lengthFeedback(
          const LengthItem(
            id: 'z',
            knowledgePointId: 'math.g3.v1.u03.k001',
            prompt: 'p',
            targetMm: 12,
            allowedUnits: ['mm', 'cm'],
            mode: LengthMode.limit,
            maxPieces: 2,
          ),
          ['cm', 'mm', 'mm'],
        ),
        contains('块数'),
      );
    });

    test('换条：10 根并成 1 根、1 根拆成 10 根；材料不够或放不下返回 null', () {
      final ten = List.filled(10, 'mm');
      expect(applyExchange(ten, 'mm>cm'), ['cm']);
      expect(applyExchange(ten.sublist(1), 'mm>cm'), isNull);
      expect(applyExchange(['dm'], 'dm>cm'), List.filled(10, 'cm'));
      expect(applyExchange(['cm'], 'dm>cm'), isNull);
      expect(
        applyExchange(['dm', ...List.filled(5, 'cm')], 'dm>cm'),
        isNull,
        reason: '拆完 15 根放不下',
      );
      expect(applyExchange(['cm'], 'cm>dm'), isNull);
    });

    test('换条题判定只看剩下的条块，不计次序', () {
      final it = _byMode(LengthMode.exchange, kp: 'k002');
      expect(judgeExchange(it, ['dm']), isTrue);
      expect(judgeExchange(it, List.filled(10, 'cm')), isFalse);
      expect(judgeExchange(it, []), isFalse);
    });

    test('解析：各 mode 的数据校验', () {
      String one(Map<String, dynamic> extra) => jsonEncode({
        'items': [
          {
            'id': 'x',
            'itemType': 'math.build',
            'variant': 'B4',
            'knowledgePoint': 'math.g3.v1.u03.k001',
            'prompt': 'p',
            'targetMm': 18,
            'allowedUnits': ['mm', 'cm'],
            ...extra,
          },
        ],
      });
      expect(
        () => parseLengthItems(one({'mode': 'bogus'})),
        throwsFormatException,
      );
      // estimate：缺物品、选项不足三个、答案越界
      expect(
        () => parseLengthItems(one({'mode': 'estimate'})),
        throwsFormatException,
      );
      expect(
        () => parseLengthItems(
          one({
            'mode': 'estimate',
            'object': {'name': 'a'},
            'estimateOptions': ['1', '2'],
            'estimateAnswer': 0,
          }),
        ),
        throwsFormatException,
      );
      expect(
        () => parseLengthItems(
          one({
            'mode': 'estimate',
            'object': {'name': 'a'},
            'estimateOptions': ['1', '2', '3'],
            'estimateAnswer': 3,
          }),
        ),
        throwsFormatException,
      );
      // limit：块数不够拼（18 毫米最少 9 块）
      expect(
        () => parseLengthItems(one({'mode': 'limit', 'maxPieces': 8})),
        throwsFormatException,
      );
      expect(
        parseLengthItems(one({'mode': 'limit', 'maxPieces': 9}))
            .single
            .maxPieces,
        9,
      );
      // compare：两件一样长
      expect(
        () => parseLengthItems(
          one({
            'mode': 'compare',
            'object': {'name': 'a'},
            'compareTarget': {'name': 'b', 'mm': 18},
          }),
        ),
        throwsFormatException,
      );
      // exchange：规则不是相邻 10 换 1、目标与终态不一致
      expect(
        () => parseLengthItems(
          one({
            'mode': 'exchange',
            'exchange': ['mm>dm'],
            'goalPieces': ['dm'],
            'targetMm': 100,
          }),
        ),
        throwsFormatException,
      );
      expect(
        () => parseLengthItems(
          one({
            'mode': 'exchange',
            'exchange': ['mm>cm'],
            'goalPieces': ['cm', 'cm'],
            'targetMm': 10,
          }),
        ),
        throwsFormatException,
      );
    });

    test('一组题只有 3 种 mode 会被查出', () {
      final three = [
        for (final m in [
          LengthMode.measure,
          LengthMode.estimate,
          LengthMode.limit,
          LengthMode.measure,
          LengthMode.limit,
        ])
          LengthItem(
            id: m.name,
            knowledgePointId: 'math.g3.v1.u03.k001',
            prompt: 'p',
            targetMm: 5,
            allowedUnits: const ['mm'],
            mode: m,
          ),
      ];
      expect(lengthModeCoverageProblem(three), isNotNull);
    });

    test('毫米数说成话；每组题数默认 5，读 groupSize', () {
      expect(lengthText(170), '1 分米 7 厘米');
      expect(lengthText(125), '1 分米 2 厘米 5 毫米');
      expect(lengthText(8), '8 毫米');
      expect(lengthGroupSizeOf('{"items":[]}'), 5);
      expect(lengthGroupSizeOf('{"groupSize":3,"items":[]}'), 3);
    });
  });

  for (final size in _sizes) {
    final tag = '${size.width.toInt()}×${size.height.toInt()}';

    testWidgets('$tag 先估后量：估对才开放条块，估错只提示方向，量完并排显示', (t) async {
      final it = _byMode(LengthMode.estimate, kp: 'k001');
      await _pump(t, size, [it]);
      _expectButtonFonts(t); // 三个估计选项
      expect(
        find.byKey(const Key('length-add-cm')),
        findsNothing,
        reason: '没估之前不给条块',
      );
      final wrong = [0, 1, 2].firstWhere((i) => i != it.estimateAnswer);
      await _tap(t, 'length-estimate-$wrong');
      expect(find.byKey(const Key('length-feedback')), findsOneWidget);
      // MA-303：估错也算错：出 ✗ 和回去看讲解。
      expect(find.byKey(const Key('verdict-wrong')), findsOneWidget);
      expect(find.byKey(const Key('length-hint')), findsOneWidget);
      expect(find.byKey(const Key('length-add-cm')), findsNothing);
      await _tap(t, 'length-estimate-${it.estimateAnswer}');
      expect(find.byKey(const Key('length-add-cm')), findsOneWidget);
      expect(find.textContaining('你估的'), findsOneWidget);
      _actionsOnScreen(t, size);
      for (var i = 0; i < 3; i++) {
        await _tap(t, 'length-add-cm');
      }
      await _tap(t, 'length-check');
      final text = t
          .widget<Text>(find.byKey(const Key('length-estimate-result')))
          .data!;
      expect(text, contains('你估的：${it.estimateOptions[it.estimateAnswer!]}'));
      expect(text, contains('量出的：${lengthText(it.targetMm)}'));
      expect(find.byKey(const Key('length-next')), findsOneWidget);
    });

    testWidgets('$tag 换条：并成一根/拆成十根，换完才算过；材料不够有提示', (t) async {
      final merge = _byMode(LengthMode.exchange, kp: 'k001');
      await _pump(t, size, [merge]);
      _expectButtonFonts(t); // 换条按钮
      _actionsOnScreen(t, size);
      await _tap(t, 'length-exchange-mm>cm');
      expect(
        find.byKey(const Key('length-feedback')),
        findsOneWidget,
        reason: '板上没有条块，换不了',
      );
      for (var i = 0; i < 10; i++) {
        await _tap(t, 'length-add-mm');
      }
      await _tap(t, 'length-check');
      expect(
        find.byKey(const Key('length-next')),
        findsNothing,
        reason: '长度够了但还没换',
      );
      expect(
        t.widget<Text>(find.byKey(const Key('length-feedback'))).data,
        contains('换条'),
      );
      await _tap(t, 'length-exchange-mm>cm');
      expect(find.byKey(const Key('length-placed-0')), findsOneWidget);
      expect(find.byKey(const Key('length-placed-1')), findsNothing);
      await _tap(t, 'length-check');
      expect(find.byKey(const Key('length-next')), findsOneWidget);
    });

    testWidgets('$tag 换条拆：1 根分米条拆成 10 根厘米条', (t) async {
      final split = _all().firstWhere(
        (i) => i.mode == LengthMode.exchange && i.exchange.first == 'dm>cm',
      );
      await _pump(t, size, [split]);
      await _tap(t, 'length-add-dm');
      await _tap(t, 'length-exchange-dm>cm');
      expect(find.byKey(const Key('length-placed-9')), findsOneWidget);
      await _tap(t, 'length-check');
      expect(find.byKey(const Key('length-next')), findsOneWidget);
    });

    testWidgets('$tag 比长短：先拼两件，再点出更长的，最后拼出差', (t) async {
      final it = _byMode(LengthMode.compare, kp: 'k001');
      await _pump(t, size, [it]);
      expect(find.byKey(const Key('length-stage')), findsOneWidget);
      // 第一件拼错：只提示长短
      await _tap(t, 'length-add-mm');
      await _tap(t, 'length-check');
      expect(find.byKey(const Key('length-feedback')), findsOneWidget);
      await _tap(t, 'length-clear');
      // 第一件、第二件
      for (final mm in [it.targetMm, it.compareTarget!.mm]) {
        for (final u in ['cm', 'mm']) {
          final n = u == 'cm' ? mm ~/ 10 : mm % 10;
          for (var i = 0; i < n; i++) {
            await _tap(t, 'length-add-$u');
          }
        }
        await _tap(t, 'length-check');
      }
      expect(find.byKey(const Key('length-done-0')), findsOneWidget);
      expect(find.byKey(const Key('length-done-1')), findsOneWidget);
      _expectButtonFonts(t); // 「谁更长」两个按钮
      // 点错一次，再点对
      await _tap(t, it.longerIsFirst ? 'length-pick-b' : 'length-pick-a');
      expect(
        find.byKey(const Key('length-pick-a')),
        findsOneWidget,
        reason: '点错还在选',
      );
      await _tap(t, it.longerIsFirst ? 'length-pick-a' : 'length-pick-b');
      for (var i = 0; i < it.differenceMm; i++) {
        await _tap(t, 'length-add-mm');
      }
      _actionsOnScreen(t, size);
      await _tap(t, 'length-check');
      expect(find.byKey(const Key('length-next')), findsOneWidget);
    });

    testWidgets('$tag 限块数：长度对但块数超限不过，换大条后才过', (t) async {
      final it = _all().firstWhere(
        (i) => i.mode == LengthMode.limit && i.targetMm == 18,
      );
      expect(it.maxPieces, 9);
      await _pump(t, size, [it]);
      expect(
        t.widget<Text>(find.byKey(const Key('length-tray-label'))).data,
        contains('最多用 9 块'),
      );
      for (var i = 0; i < 10; i++) {
        await _tap(t, 'length-add-mm');
      }
      await _tap(t, 'length-check');
      expect(find.byKey(const Key('length-next')), findsNothing);
      await _tap(t, 'length-clear');
      await _solve(t, it);
      expect(find.byKey(const Key('length-next')), findsOneWidget);
    });

    testWidgets('$tag 拼量带物品：画出物品条和对齐线，拼对出现下一题', (t) async {
      final it = _all().firstWhere(
        (i) => i.mode == LengthMode.measure && i.object != null,
      );
      await _pump(t, size, [it]);
      expect(
        find.byKey(Key('length-object-${it.object!.name}')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('length-align-line')), findsOneWidget);
      _actionsOnScreen(t, size);
      await _solve(t, it);
      expect(find.byKey(const Key('length-next')), findsOneWidget);
    });

    testWidgets('$tag 第 1 课整组（5 题，4 种以上玩法）走到结算页', (t) async {
      final source = File(_path).readAsStringSync();
      final l = lessonsOfUnit(3).firstWhere((l) => l.mainGame == 'length');
      final items = parseLengthItems(
        filterItemsByKnowledgePoints(source, l.kpIds),
      );
      expect(items.length, greaterThan(5), reason: '题多于一组时页面只做一组');
      await _pump(t, size, items);
      for (var i = 0; i < 5; i++) {
        expect(find.text('第 ${i + 1} / 5 题'), findsOneWidget);
        await _solve(t, items[i]);
        await _tap(t, 'length-next');
      }
      expect(find.byKey(const Key('length-summary')), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('$tag 第 2 课整组（5 题）走到结算页', (t) async {
      final source = File(_path).readAsStringSync();
      final l = lessonsOfUnit(3).lastWhere((l) => l.mainGame == 'length');
      final items = parseLengthItems(
        filterItemsByKnowledgePoints(source, l.kpIds),
      );
      await _pump(t, size, items);
      for (var i = 0; i < 5; i++) {
        await _solve(t, items[i]);
        await _tap(t, 'length-next');
      }
      expect(find.byKey(const Key('length-summary')), findsOneWidget);
    });
  }

  testWidgets('读屏语义点按：不用指针也能放条块、换条、检查', (t) async {
    final handle = t.ensureSemantics();
    final it = _byMode(LengthMode.exchange, kp: 'k001');
    await _pump(t, _sizes.last, [it]);
    for (var i = 0; i < 10; i++) {
      await t.ensureVisible(find.byKey(const Key('length-add-mm')));
      await _semTap(t, 'length-add-mm');
      await t.pump();
    }
    expect(find.byKey(const Key('length-placed-9')), findsOneWidget);
    await _semTap(t, 'length-exchange-mm>cm');
    await t.pump();
    expect(find.byKey(const Key('length-placed-0')), findsOneWidget);
    expect(find.byKey(const Key('length-placed-1')), findsNothing);
    await _semTap(t, 'length-check');
    await t.pump();
    expect(find.byKey(const Key('length-next')), findsOneWidget);
    handle.dispose();
  });

  testWidgets('只记第一次作答：先错后对只上报一次', (t) async {
    final it = _byMode(LengthMode.measure, kp: 'k001');
    var reports = 0;
    t.view.physicalSize = _sizes.first;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LengthPracticePage(
            items: [it],
            tracker: MasteryTracker(),
            onMasteryDrafts: (_) => reports++,
          ),
        ),
      ),
    );
    await _tap(t, 'length-add-mm');
    await _tap(t, 'length-check');
    final afterWrong = reports;
    await _tap(t, 'length-clear');
    await _solve(t, it);
    expect(reports, afterWrong);
  });
}
