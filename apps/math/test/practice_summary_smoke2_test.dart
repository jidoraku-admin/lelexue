// MA-65：结算页冒烟测试第二批（#4438）。
// 分数运算、质量、配对、尺子：玩到结算页，390 与 1280 宽下显示结果、不溢出。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/fraction_ops_judge.dart';
import 'package:lelexue_math/build/fraction_ops_page.dart';
import 'package:lelexue_math/build/pairing_judge.dart';
import 'package:lelexue_math/build/pairing_page.dart';
import 'package:lelexue_math/build/ruler_judge.dart';
import 'package:lelexue_math/build/ruler_page.dart';
import 'package:material_ui/material_ui.dart';

String _data(String name) =>
    File('assets/pep/g3a/data/math-g3-$name.json').readAsStringSync();

/// 按各页玩法做对本题，直到出现「下一题/完成」按钮。
Future<void> _solve(WidgetTester t, String name, String p) async {
  Future<void> tapKey(String k) async {
    final f = find.byKey(Key(k));
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pump();
  }

  if (name == '尺子') {
    // 逐格加刻度并检查，直到判对（检查只记第一次成绩，不影响结算）。
    for (
      var i = 0;
      i < 600 && find.byKey(const Key('ruler-next')).evaluate().isEmpty;
      i++
    ) {
      await tapKey('ruler-plus');
      await tapKey('ruler-check');
    }
  } else if (name == '配对') {
    final it = parsePairingItems(_data('unit07-pairing-items')).first;
    for (final pr in it.allPairs) {
      await tapKey('pairing-top-${pr.$1}');
      await tapKey('pairing-bottom-${pr.$2}');
    }
    await tapKey('pairing-total-${it.allPairs.length}');
    await tapKey('pairing-check');
  } else {
    final it = parseFractionOpsItems(_data('unit06-fraction-ops-items')).first;
    if (it.mode == FractionOpsMode.compare) {
      await tapKey('fops-choice-${compareFractions(it).name}');
    } else {
      for (var i = it.startShaded; i < it.targetShaded; i++) {
        await tapKey('fops-result-cell-$i');
      }
    }
    await tapKey('fops-check');
  }
}

void main() {
  final cases = <String, ({Widget Function() page, String prefix})>{
    '分数运算': (
      page: () => FractionOpsPracticePage(
        items: [
          parseFractionOpsItems(_data('unit06-fraction-ops-items')).first,
        ],
      ),
      prefix: 'fops',
    ),
    '配对': (
      page: () => PairingPracticePage(
        items: [parsePairingItems(_data('unit07-pairing-items')).first],
      ),
      prefix: 'pairing',
    ),
    '尺子': (
      page: () => RulerPracticePage(
        items: [parseRulerItems(_data('unit03-ruler-items')).first],
      ),
      prefix: 'ruler',
    ),
  };

  for (final width in [390.0, 1280.0]) {
    for (final e in cases.entries) {
      testWidgets('${e.key}练习 ${width.toInt()} 宽：玩到结算页并显示结果', (t) async {
        t.view.physicalSize = Size(width, width < 600 ? 844 : 900);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(MaterialApp(home: Scaffold(body: e.value.page())));
        final p = e.value.prefix;
        await _solve(t, e.key, p);
        await t.ensureVisible(find.byKey(Key('$p-next')));
        await t.tap(find.byKey(Key('$p-next')));
        await t.pump();
        expect(t.takeException(), isNull);
        expect(find.byKey(Key('$p-summary')), findsOneWidget);
        expect(find.textContaining('答对'), findsOneWidget);
      });
    }
  }
}
