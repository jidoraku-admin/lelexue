import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch02_workshop_soundproof_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

// PH-IN-81③（决定 0094）：第二章工坊格子有标签、「检查」按钮有字，检验页画房间噪声衰减条。
void main() {
  testWidgets('隔音工坊 golden：搭建页格子标签与检查按钮；检验页噪声衰减条', (t) async {
    final src = File(
      'assets/pep/g8a/data/ch02-workshop-soundproof.json',
    ).readAsStringSync();
    t.view.physicalSize = const Size(390 * 2, 1500 * 2);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: LxTheme.theme(),
        home: Ch02WorkshopSoundproofPage(source: src),
      ),
    );
    await t.tap(find.byKey(const Key('w2-start')));
    await t.pump();
    for (final (part, slot) in const [
      ('brick', 'wall'),
      ('solid-door', 'door'),
      ('double-glass', 'window'),
      ('carpet', 'floor'),
      ('foam', 'inner'),
    ]) {
      await t.ensureVisible(find.byKey(ValueKey('part-$part')));
      await t.tap(find.byKey(ValueKey('part-$part')));
      await t.pump();
      await t.ensureVisible(find.byKey(ValueKey('slot-$slot')));
      await t.tap(find.byKey(ValueKey('slot-$slot')));
      await t.pump();
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_workshop_build.png'),
    );
    final check = find.descendant(
      of: find.byKey(const Key('w2-build')),
      matching: find.byType(FilledButton),
    );
    expect(check, findsOneWidget);
    await t.ensureVisible(check);
    await t.tap(check);
    await t.pump();
    await t.tap(
      find
          .byWidgetPredicate(
            (w) =>
                w.key is Key &&
                (w.key.toString()).contains('w2-pred-') &&
                !w.key.toString().contains('result'),
          )
          .first,
    );
    await t.pump();
    await t.tap(find.byKey(const Key('w2-to-test')));
    await t.pump();
    expect(find.byKey(const Key('w2-attenuation')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_workshop_test.png'),
    );
  });
}
