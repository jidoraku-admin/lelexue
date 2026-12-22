import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch02_pitch_observation_page.dart';
import 'package:lelexue_physics/ch02_workshop_soundproof_page.dart';
import 'package:lelexue_physics/ch03_workshop_kitchen_page.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-41：第二、三章观察与工坊页冒烟——用真实资源数据打开，390 与 1280 宽下不抛异常、不空白。
void main() {
  String data(String name) =>
      File('assets/pep/g8a/data/$name').readAsStringSync();

  final pages = <String, Widget Function()>{
    '音调观察 Ch02PitchObservationPage': () => Ch02PitchObservationPage(
          source: data('ch02-pitch-observation.json'),
        ),
    '隔音工坊 Ch02WorkshopSoundproofPage': () => Ch02WorkshopSoundproofPage(
          source: data('ch02-workshop-soundproof.json'),
        ),
    '厨房工坊 Ch03WorkshopKitchenPage': () => Ch03WorkshopKitchenPage(
          source: data('ch03-workshop-kitchen.json'),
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
