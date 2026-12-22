import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch01_observation.dart';
import 'package:lelexue_physics/ch01_observation_page.dart';
import 'package:lelexue_physics/ch03_melting_observation.dart';
import 'package:lelexue_physics/ch03_melting_observation_page.dart';
import 'package:lelexue_physics/ch04_mirror_image_observation.dart';
import 'package:lelexue_physics/ch04_mirror_image_observation_page.dart';
import 'package:lelexue_physics/ch04_straight_light_observation.dart';
import 'package:lelexue_physics/ch04_straight_light_observation_page.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-41：第一章观察页、第三章熔化观察页、第四章直线传播/平面镜观察页
// 390 与 1280 宽冒烟——真实资源数据，不抛异常、不空白。
void main() {
  String data(String name) =>
      File('assets/pep/g8a/data/$name').readAsStringSync();
  Map<String, dynamic> ui(String name) =>
      (jsonDecode(data(name)) as Map<String, dynamic>)['ui']
          as Map<String, dynamic>;

  final pages = <String, Widget Function()>{
    '第一章观察 Ch01ObservationPage': () => Ch01ObservationPage(
          scenario:
              parseObservationScenarios(data('ch01_observation.json')).first,
          ui: parseObservationUi(data('ch01_observation.json')),
        ),
    '熔化观察 Ch03MeltingObservationPage': () => Ch03MeltingObservationPage(
          curve: parseMeltCurves(data('ch03-melting-observation.json')).first,
          ui: ui('ch03-melting-observation.json'),
        ),
    '直线传播观察 Ch04StraightLightObservationPage': () =>
        Ch04StraightLightObservationPage(
          scenario:
              parseLightScenarios(data('ch04-straight-light-observation.json'))
                  .first,
          ui: ui('ch04-straight-light-observation.json'),
        ),
    '平面镜观察 Ch04MirrorImageObservationPage': () =>
        Ch04MirrorImageObservationPage(
          data: parseMirrorData(data('ch04-observation-mirror-image.json')),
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
