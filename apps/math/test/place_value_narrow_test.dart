// 数位竖式 360 宽：四个数位并排时，块区不能被挤成窄条。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/place_value_judge.dart';
import 'package:lelexue_math/build/place_value_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  testWidgets('360×640：四位题每个数位块区宽度够用', (t) async {
    await t.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final items = parsePlaceValueItems(
      File('assets/pep/g3a/data/math-g3-unit04-place-value-items.json')
          .readAsStringSync(),
    );
    final i = items.indexWhere((e) => e.id.endsWith('pv006')); // 608×3，四个数位
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlaceValuePracticePage(items: [items[i]], groupSize: 1),
        ),
      ),
    );
    final card = find.ancestor(
      of: find.byKey(const Key('pv-count-0')),
      matching: find.byType(LxCard),
    );
    final w = t.getSize(card.first).width;
    expect(w, greaterThanOrEqualTo(80), reason: '个位列卡片宽 $w');
  });
}
