// EN-T-760：册首页的期中、期末测试入口——能看到、没学完也能点进入口页。
import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/first_launch_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/unit_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _waitFor(WidgetTester t, Finder f) async {
  for (var i = 0; i < 100 && f.evaluate().isEmpty; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  for (final kind in ['midterm', 'final']) {
    testWidgets('册首页有 $kind 入口，点进入口页', (t) async {
      t.view.physicalSize = const Size(700, 4000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({FirstLaunchStore.key: true});
      SpeechPlayer.enabled = false;
      await t.pumpWidget(const MaterialApp(home: UnitListPage()));
      final open = find.byKey(ValueKey<String>('english-$kind-exam-open'));
      await _waitFor(t, open);
      expect(open, findsOneWidget);
      expect(find.textContaining('没到 2★'), findsWidgets);
      await t.ensureVisible(open);
      await t.pump();
      await t.tap(find.descendant(of: open, matching: find.text('去测试')));
      final start = find.byKey(const Key('exam-start'));
      await _waitFor(t, start);
      expect(start, findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
