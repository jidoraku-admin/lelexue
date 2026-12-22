// MA-65：各练习页冒烟测试（#4438）。
// 每个练习页在 390 与 1280 宽下都能打开、不抛异常、主要内容不为空
// （有文字且有可操作控件，不得整屏空白）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/angle_judge.dart';
import 'package:lelexue_math/build/angle_page.dart';
import 'package:lelexue_math/build/build_judge.dart';
import 'package:lelexue_math/build/build_page.dart';
import 'package:lelexue_math/build/expr_judge.dart';
import 'package:lelexue_math/build/expr_page.dart';
import 'package:lelexue_math/build/find_angle_judge.dart';
import 'package:lelexue_math/build/find_angle_page.dart';
import 'package:lelexue_math/build/fraction_judge.dart';
import 'package:lelexue_math/build/fraction_ops_judge.dart';
import 'package:lelexue_math/build/fraction_ops_page.dart';
import 'package:lelexue_math/build/fraction_page.dart';
import 'package:lelexue_math/build/geometry_judge.dart';
import 'package:lelexue_math/build/geometry_page.dart';
import 'package:lelexue_math/build/length_judge.dart';
import 'package:lelexue_math/build/length_page.dart';
import 'package:lelexue_math/build/measure_judge.dart';
import 'package:lelexue_math/build/measure_page.dart';
import 'package:lelexue_math/build/net_judge.dart';
import 'package:lelexue_math/build/net_page.dart';
import 'package:lelexue_math/build/occlusion_judge.dart';
import 'package:lelexue_math/build/occlusion_page.dart';
import 'package:lelexue_math/build/pairing_judge.dart';
import 'package:lelexue_math/build/pairing_page.dart';
import 'package:lelexue_math/build/place_value_judge.dart';
import 'package:lelexue_math/build/place_value_page.dart';
import 'package:lelexue_math/build/ruler_judge.dart';
import 'package:lelexue_math/build/ruler_page.dart';
import 'package:material_ui/material_ui.dart';

String _data(String name) =>
    File('assets/pep/g3a/data/math-g3-$name.json').readAsStringSync();

void main() {
  final pages = <String, Widget Function()>{
    '方块搭建': () =>
        BuildPracticePage(items: parseBuildItems(_data('unit01-build-items'))),
    '表达式': () =>
        ExprPracticePage(items: parseExprItems(_data('unit02-expr-items'))),
    '长度': () =>
        LengthPracticePage(items: parseLengthItems(_data('unit03-build-items'))),
    '质量': () =>
        MassPracticePage(items: parseMassItems(_data('unit03-measure-items'))),
    '尺子': () =>
        RulerPracticePage(items: parseRulerItems(_data('unit03-ruler-items'))),
    '数位': () => PlaceValuePracticePage(
        items: parsePlaceValueItems(_data('unit04-place-value-items'))),
    '角': () =>
        AnglePracticePage(items: parseAngleItems(_data('unit05-build-items'))),
    '找角': () => FindAnglePracticePage(
        items: parseFindAngleItems(_data('unit05-find-angle-items'))),
    '几何': () => GeometryPracticePage(
        items: parseGeometryItems(_data('unit05-geometry-items'))),
    '分数': () => FractionPracticePage(
        items: parseFractionItems(_data('unit06-build-items'))),
    '分数运算': () => FractionOpsPracticePage(
        items: parseFractionOpsItems(_data('unit06-fraction-ops-items'))),
    '配对': () => PairingPracticePage(
        items: parsePairingItems(_data('unit07-pairing-items'))),
    '展开图': () =>
        NetPracticePage(items: parseNetItems(_data('unit01-net-items'))),
    '遮挡': () => OcclusionPracticePage(
        items: parseOcclusionItems(_data('unit01-occlusion-items'))),
  };

  for (final width in [390.0, 1280.0]) {
    for (final e in pages.entries) {
      testWidgets('${e.key}练习页 ${width.toInt()} 宽：能打开且不空白', (t) async {
        t.view.physicalSize = Size(width, width < 600 ? 844 : 900);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(MaterialApp(home: Scaffold(body: e.value())));
        await t.pump(const Duration(milliseconds: 300));
        final ex = t.takeException();
        if (ex != null) {
          fail("${e.key}@${width.toInt()}: $ex");
        }
        expect(find.byType(Text), findsWidgets, reason: '至少有题面文字');
        final controls = find.byWidgetPredicate((w) =>
            w is GestureDetector ||
            w is InkWell ||
            w is ButtonStyleButton ||
            w is Draggable);
        expect(controls, findsWidgets, reason: '至少有可操作控件');
      });
    }
  }
}
