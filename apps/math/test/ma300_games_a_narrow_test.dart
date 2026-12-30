// MA-300 游戏A组：360×640 重查——展开图六个盒面、天平砝码一屏内看得到；
// 刻度尺、凑数框选的按钮固定在屏内；凑数框选的提示句在窄屏换行不裁。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/measure_judge.dart';
import 'package:lelexue_math/build/measure_page.dart';
import 'package:lelexue_math/build/net_judge.dart';
import 'package:lelexue_math/build/net_page.dart';
import 'package:lelexue_math/build/ruler_judge.dart';
import 'package:lelexue_math/build/ruler_page.dart';
import 'package:lelexue_math/build/sum_pick_judge.dart';
import 'package:lelexue_math/build/sum_pick_page.dart';
import 'package:material_ui/material_ui.dart';

const _data = 'assets/pep/g3a/data/';

Future<void> _size(WidgetTester t, Size s) async {
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  testWidgets('360×640 展开图折纸盒：六个盒面和折起来按钮同屏，不用滚动', (t) async {
    await _size(t, const Size(360, 640));
    final item = parseNetItems(
      File('${_data}math-g3-unit01-net-items.json').readAsStringSync(),
    ).firstWhere((i) => i.foldable);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NetPracticePage(items: [item], groupSize: 1)),
      ),
    );
    await t.pump();
    final fold = t.getRect(find.byKey(const Key('net-fold')));
    for (final face in netFaceNames) {
      final r = t.getRect(find.byKey(Key('net-slot-$face')));
      expect(r.bottom, lessThanOrEqualTo(fold.top), reason: '$face 被按钮压住 $r');
      expect(r.top, greaterThan(0));
      expect(r.height, lessThanOrEqualTo(40), reason: '矮屏盒面应缩小');
    }
    expect(
      t.getRect(find.byKey(const Key('net-board'))).height,
      lessThanOrEqualTo(3 * 38.0),
      reason: '矮屏展开图面片缩小到 38',
    );
  });

  testWidgets('360×640 天平：砝码行在底部按钮上方，一屏内点得到', (t) async {
    await _size(t, const Size(360, 640));
    final items = parseMassItems(
      File('${_data}math-g3-unit03-measure-items.json').readAsStringSync(),
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MassPracticePage(items: items, groupSize: 5)),
      ),
    );
    await t.pump();
    final check = t.getRect(find.byKey(const Key('measure-check')));
    for (final g in items.first.weightSteps) {
      final r = t.getRect(find.byKey(Key('measure-weight-$g')));
      expect(r.bottom, lessThanOrEqualTo(check.top), reason: '$g 克砝码被按钮盖住 $r');
    }
  });

  testWidgets('360×640 刻度尺：量好了固定在底栏，提示出现后仍在屏内', (t) async {
    await _size(t, const Size(360, 640));
    final items = parseRulerItems(
      File('${_data}math-g3-unit03-ruler-items.json').readAsStringSync(),
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: RulerPracticePage(items: items, groupSize: 5)),
      ),
    );
    await t.pump();
    final before = t.getRect(find.byKey(const Key('ruler-check')));
    await t.tap(find.byKey(const Key('ruler-plus')));
    await t.pump();
    await t.tap(find.byKey(const Key('ruler-check')));
    await t.pump();
    expect(find.byKey(const Key('ruler-feedback')), findsOneWidget);
    final check = t.getRect(find.byKey(const Key('ruler-check')));
    expect(check.bottom, lessThanOrEqualTo(640), reason: '$check');
    expect(check.top, before.top, reason: '提示出现后按钮不被推走');
    expect(check.width, greaterThan(200));
  });

  testWidgets('360×640 凑数框选：提示句换行不裁、框错后重新摆仍在屏内', (t) async {
    await _size(t, const Size(360, 640));
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final items = parseSumPickItems(
      File('${_data}math-g3-unit02-sum-pick-items.json').readAsStringSync(),
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SumPickPracticePage(
            items: items,
            groupSize: 3,
            playSound: false,
          ),
        ),
      ),
    );
    await t.pump();
    final tip = t.getRect(find.text('用手指在数字上滑一下，框住相邻的数'));
    expect(tip.right, lessThanOrEqualTo(360), reason: '提示句被裁出屏 $tip');
    final restart = t.getRect(find.byKey(const Key('sum-pick-restart')));
    expect(restart.bottom, lessThanOrEqualTo(640));
    expect(restart.width, greaterThan(200));
    // 框错一次（单格），出现提示后按钮位置不变。
    final cell = find.byKey(const Key('sum-pick-cell-0-0'));
    await t.tap(cell);
    await t.pump();
    await t.tap(cell);
    await t.pump();
    expect(
      t.getRect(find.byKey(const Key('sum-pick-restart'))).top,
      restart.top,
      reason: '提示出现后重新摆不被推走',
    );
  });
}
