import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch03_boiling_observation.dart';
import 'package:lelexue_physics/ch03_boiling_observation_page.dart';
import 'package:lelexue_physics/ch03_sublimation_page.dart';
import 'package:lelexue_physics/ch03_sublimation_questions.dart';
import 'package:lelexue_physics/ch03_temperature_page.dart';
import 'package:lelexue_physics/ch04_reflection_observation.dart';
import 'package:lelexue_physics/ch04_reflection_observation_page.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-41：第三、四章观察/概念页冒烟——真实资源数据，390 与 1280 宽下不抛异常、不空白。
void main() {
  String data(String name) =>
      File('assets/pep/g8a/data/$name').readAsStringSync();

  final pages = <String, Widget Function()>{
    '沸腾观察 Ch03BoilingObservationPage': () => Ch03BoilingObservationPage(
          observation:
              BoilingObservation.parse(data('ch03-boiling-observation.json')),
        ),
    '升华概念 Ch03SublimationPage': () => Ch03SublimationPage(
          level: parseSublimationLevel(data('ch03-sublimation-concept.json')),
        ),
    '温度概念 Ch03TemperaturePage': () => Ch03TemperaturePage(
          level: const ChoiceLevelLoader()
              .parseLevel(data('ch03-temperature-concept.json')),
        ),
    '反射观察 Ch04ReflectionObservationPage': () =>
        Ch04ReflectionObservationPage(
          data: parseReflectionData(data('ch04-observation-reflection.json')),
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
