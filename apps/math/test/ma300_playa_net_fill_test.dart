// MA-300 玩法通关A组（组件测试）：展开图折纸盒、单元 4 第 8 课（数字编码）应用挑战含填空题——
// 按数据文件里的正确答案程序化走到结算页；每类各故意答错一次；360×640 与 1905×840 各跑一遍。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/net_judge.dart';
import 'package:lelexue_math/build/net_page.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';

const _data = 'assets/pep/g3a/data/';
const _sizes = [Size(360, 640), Size(1905, 840)];

Future<void> _size(WidgetTester t, Size s) async {
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Future<void> _tap(WidgetTester t, Finder f, [String why = '']) async {
  expect(f, findsOneWidget, reason: '$f $why');
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await t.pump();
  final ex = t.takeException();
  if (ex != null) {
    fail('点 $f $why 后出现异常：${ex is FlutterError ? ex.toStringDeep() : ex}');
  }
}

Future<void> _tapKey(WidgetTester t, String key, [String why = '']) =>
    _tap(t, find.byKey(Key(key)), why);

Future<void> _mount(WidgetTester t, Widget page) async {
  await t.pumpWidget(const SizedBox());
  await t.pumpWidget(MaterialApp(home: Scaffold(body: page)));
  await t.pump();
}

// ───────────────────────── 展开图折纸盒 ─────────────────────────

Future<void> _place(
  WidgetTester t,
  NetItem it,
  String piece,
  String face,
) async {
  await _tapKey(t, 'net-piece-$piece', it.id);
  await _tapKey(t, 'net-slot-$face', it.id);
}

Future<void> _netWalk(WidgetTester t, {required bool wrongFirst}) async {
  final items = parseNetItems(
    File('${_data}math-g3-unit01-net-items.json').readAsStringSync(),
  );
  expect(items.length, 9);
  await _mount(t, NetPracticePage(items: items, groupSize: items.length));
  var wrongCannotDone = !wrongFirst, wrongFoldDone = !wrongFirst;
  for (final it in items) {
    if (!it.foldable) {
      if (!wrongCannotDone) {
        wrongCannotDone = true;
        await _tapKey(t, 'net-fold', '${it.id} 不能折的却点「折起来」');
        expect(find.byKey(const Key('net-feedback')), findsOneWidget);
        expect(find.byKey(const Key('net-next')), findsNothing);
      }
      await _tapKey(t, 'net-cannot', it.id);
    } else {
      final loose = [
        for (final p in it.pieces)
          if (p.id != it.fixedPiece) p.id,
      ];
      if (!wrongFoldDone) {
        wrongFoldDone = true;
        // 前两片互换放错，再折：应提示、不过关；取回后改放对。
        final a = loose[0], b = loose[1];
        await _place(t, it, a, it.faces[b]!);
        await _place(t, it, b, it.faces[a]!);
        for (final p in loose.skip(2)) {
          await _place(t, it, p, it.faces[p]!);
        }
        await _tapKey(t, 'net-fold', '${it.id} 互换放错');
        expect(find.byKey(const Key('net-next')), findsNothing);
        expect(find.byKey(const Key('net-feedback')), findsOneWidget);
        await _tapKey(t, 'net-slot-${it.faces[b]}', '取回 $a');
        await _tapKey(t, 'net-slot-${it.faces[a]}', '取回 $b');
        await _place(t, it, a, it.faces[a]!);
        await _place(t, it, b, it.faces[b]!);
      } else {
        for (final p in loose) {
          await _place(t, it, p, it.faces[p]!);
        }
      }
      await _tapKey(t, 'net-fold', it.id);
    }
    expect(find.byKey(const Key('net-next')), findsOneWidget, reason: it.id);
    await _tapKey(t, 'net-next', it.id);
  }
  expect(find.byKey(const Key('net-summary')), findsOneWidget);
  if (wrongFirst) {
    expect(
      find.textContaining('一次答对 ${items.length - 2} / ${items.length} 题'),
      findsOneWidget,
    );
  }
}

// ───────────────────────── 单元 4 第 8 课：应用挑战（含填空） ─────────────────────────

/// 第 8 课「数字编码」的闯＝应用挑战，取知识点 k011、k012 的 16 题（含 2 道真填空 a075、a077）。
List<Unit01Item> _lesson8Items() {
  final spec = unitSpecFor(4)!;
  final all = parseUnit01Items(
    File('${_data}math-g3-unit04-apply-items.json').readAsStringSync(),
    allowedGames: spec.allowedGames,
  );
  return [
    for (final i in all)
      if (i.id.endsWith('k011') || i.id.endsWith('k012')) i,
  ];
}

Future<void> _applyWalk(WidgetTester t, {required bool wrong}) async {
  final items = _lesson8Items();
  expect(items.length, 16);
  expect(items.where((i) => i.blanks != null).length, 2);
  await _mount(
    t,
    Unit01Page(
      items: const [],
      applyItems: items,
      startInApply: true,
      showConcepts: false,
      groupSize: items.length,
    ),
  );
  var wrongChoice = !wrong, wrongFill = !wrong;
  for (var guard = 0; guard < 40; guard++) {
    if (find.byKey(const Key('apply-summary')).evaluate().isNotEmpty) break;
    // MA-302：应用挑战一局≤10 题，局间点「下一局」。
    final nextRound = find.byKey(const Key('apply-next-round'));
    if (nextRound.evaluate().isNotEmpty) {
      await _tap(t, nextRound, '下一局');
      continue;
    }
    final promptTxt =
        t.widget<Text>(find.byKey(const Key('prompt'))).data ?? '';
    final it = items.firstWhere(
      (i) => promptTxt
          .replaceAll(' ', '')
          .startsWith(i.prompt.replaceAll(' ', '').substring(0, 8)),
      orElse: () => fail('题面对不上数据：$promptTxt'),
    );
    if (it.blanks != null) {
      if (!wrongFill) {
        wrongFill = true;
        for (var k = 0; k < it.blanks!.length; k++) {
          await t.enterText(find.byKey(Key('fill-$k')), '0');
          await t.pump();
        }
        await _tapKey(t, 'fill-submit', '${it.id} 全填 0');
        expect(find.byKey(const Key('feedback')), findsWidgets);
        expect(find.byKey(Key('fill-done-0')), findsNothing, reason: '填错不应锁定');
      }
      for (var k = 0; k < it.blanks!.length; k++) {
        await t.enterText(find.byKey(Key('fill-$k')), it.blanks![k]);
        await t.pump();
      }
      await _tapKey(t, 'fill-submit', it.id);
      expect(
        find.byKey(const Key('fill-done-0')),
        findsOneWidget,
        reason: it.id,
      );
    } else {
      if (!wrongChoice) {
        wrongChoice = true;
        await _tapKey(t, 'option-${it.distractors.first}', '${it.id} 选错');
        expect(find.byKey(const Key('feedback')), findsWidgets);
      } else {
        await _tapKey(t, 'option-${it.answer}', it.id);
      }
    }
    final next = find.byKey(const Key('math-next-item'));
    if (next.evaluate().isNotEmpty) await _tap(t, next, it.id);
  }
  expect(find.byKey(const Key('apply-summary')), findsOneWidget);
}

void main() {
  for (final size in _sizes) {
    final tag = '${size.width.toInt()}×${size.height.toInt()}';

    testWidgets('展开图折纸盒 $tag：9 题（可折/不可折）按数据答案走到结算', (t) async {
      await _size(t, size);
      await _netWalk(t, wrongFirst: false);
      expect(t.takeException(), isNull);
    });

    testWidgets('展开图折纸盒 $tag：故意放错两片再折、错点「折起来」各一次，仍到结算', (t) async {
      await _size(t, size);
      await _netWalk(t, wrongFirst: true);
      expect(t.takeException(), isNull);
    });

    testWidgets('单元4第8课填空闯关 $tag：16 题（含 2 道填空）全对到结算', (t) async {
      await _size(t, size);
      await _applyWalk(t, wrong: false);
      expect(find.textContaining('16 / 16'), findsWidgets);
      expect(t.takeException(), isNull);
    });

    testWidgets('单元4第8课填空闯关 $tag：故意选错一题、填错一题，仍到结算', (t) async {
      await _size(t, size);
      await _applyWalk(t, wrong: true);
      expect(t.takeException(), isNull);
    });
  }
}
