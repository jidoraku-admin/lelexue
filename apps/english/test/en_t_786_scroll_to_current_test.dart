import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/domain/lesson_catalog.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit_loader.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:io';

/// EN-T-786：第一课学完后再进单元页，「当前课」自动滚到首屏，手机上不用自己往下找「下一步」。
void main() {
  setUp(() => (rootBundle as CachingAssetBundle).clear());
  Future<double> lesson2Top(
    WidgetTester tester, {
    required bool firstDone,
  }) async {
    SharedPreferences.setMockInitialValues({});
    if (firstDone) {
      final u = const UnitLoader().parse(
        File('assets/data/pep/unit1.json').readAsStringSync(),
      );
      final l = lessonsOf(u).first;
      final p = Progress()..markLearned(l.number);
      for (final s in l.steps) {
        p.record(s.level.id, 2);
      }
      await ProgressStore(unitCode: u.code).save(p);
    }
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pumpAndSettle();
    return tester
        .getTopLeft(
          find.byKey(const ValueKey<String>('lesson-2'), skipOffstage: false),
        )
        .dy;
  }

  testWidgets('一课都没学：不乱滚，第二课仍在折线下面', (tester) async {
    final top = await lesson2Top(tester, firstDone: false);
    expect(top, greaterThan(400));
  });

  testWidgets('第一课已学完：第二课卡片滚到屏幕上半部', (tester) async {
    final top = await lesson2Top(tester, firstDone: true);
    expect(top, lessThan(200));
    expect(top, greaterThanOrEqualTo(0));
  });
}
