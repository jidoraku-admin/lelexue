import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch05_lens_concept_page.dart';
import 'package:lelexue_physics/ch05_lens_image_observation.dart';
import 'package:lelexue_physics/ch05_lens_image_observation_page.dart';
import 'package:lelexue_physics/ch05_workshop_telescope.dart';
import 'package:lelexue_physics/ch05_workshop_telescope_page.dart';
import 'package:lelexue_physics/ch06_density_observation_page.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-41：第五、六章观察/概念/工坊页冒烟——真实资源数据，390 与 1280 宽下不抛异常、不空白。
void main() {
  String data(String name) =>
      File('assets/pep/g8a/data/$name').readAsStringSync();

  final pages = <String, Widget Function()>{
    '凸透镜概念 Ch05LensConceptPage': () => Ch05LensConceptPage(
          level: const ChoiceLevelLoader()
              .parseLevel(data('ch05-lens-concept.json')),
        ),
    '成像观察 Ch05LensImageObservationPage': () =>
        Ch05LensImageObservationPage(
          data: parseLensData(data('ch05-observation-lens-image.json')),
        ),
    '望远镜工坊 Ch05WorkshopTelescopePage': () => Ch05WorkshopTelescopePage(
          data: parseTelescopeData(data('ch05-workshop-telescope.json')),
        ),
    '密度观察 Ch06DensityObservationPage': () => Ch06DensityObservationPage(
          source: data('ch06-observation-density.json'),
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
