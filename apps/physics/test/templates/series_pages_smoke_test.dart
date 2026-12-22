import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch03_melting_series_page.dart';
import 'package:lelexue_physics/ch04_mirror_image_series_page.dart';
import 'package:lelexue_physics/ch04_refraction_series_page.dart';
import 'package:lelexue_physics/ch04_straight_light_series_page.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-41：观察系列页冒烟——用真实资源数据打开，390 与 1280 宽下不抛异常、不空白。
void main() {
  String data(String name) =>
      File('assets/pep/g8a/data/$name').readAsStringSync();

  final pages = <String, Widget Function()>{
    '熔化观察 Ch03MeltingSeriesPage': () =>
        Ch03MeltingSeriesPage(source: data('ch03-melting-observation.json')),
    '平面镜成像 Ch04MirrorImageSeriesPage': () => Ch04MirrorImageSeriesPage(
          source: data('ch04-observation-mirror-image.json'),
        ),
    '折射观察 Ch04RefractionSeriesPage': () => Ch04RefractionSeriesPage(
          source: data('ch04-observation-refraction.json'),
        ),
    '光沿直线 Ch04StraightLightSeriesPage': () =>
        Ch04StraightLightSeriesPage(
          source: data('ch04-straight-light-observation.json'),
        ),
  };
  const sizes = {'390': Size(390, 844), '1280': Size(1280, 800)};

  for (final p in pages.entries) {
    for (final s in sizes.entries) {
      testWidgets('${p.key} @${s.key} 能打开且内容不为空', (t) async {
        await t.binding.setSurfaceSize(s.value);
        addTearDown(() => t.binding.setSurfaceSize(null));
        await t.pumpWidget(MaterialApp(home: p.value()));
        await t.pump(const Duration(milliseconds: 300));
        expect(t.takeException(), isNull);
        final texts = t
            .widgetList<Text>(find.byType(Text))
            .where((w) =>
                (w.data ?? w.textSpan?.toPlainText() ?? '').trim().isNotEmpty);
        expect(texts, isNotEmpty, reason: '整屏没有任何文字');
        final controls = find.byWidgetPredicate(
          (w) =>
              w is ButtonStyleButton ||
              w is Slider ||
              w is TextField ||
              w is InkWell ||
              w is GestureDetector,
        );
        expect(controls, findsWidgets, reason: '没有可操作控件');
      });
    }
  }
}
