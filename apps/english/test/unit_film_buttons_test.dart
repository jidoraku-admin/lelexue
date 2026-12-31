import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/pep_appendix_page.dart';
import 'package:lelexue_english/ui/pep_extras_page.dart';
import 'package:material_ui/material_ui.dart';

/// 单元片的选看入口：字母页、Reading time、复习与附录页页首。
void main() {
  setUp(() {
    (rootBundle as CachingAssetBundle).clear();
    SpeechPlayer.enabled = false;
  });

  Future<void> settle(WidgetTester t, Key key) async {
    for (var i = 0; i < 25; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await t.pump(const Duration(milliseconds: 100));
      if (find.byKey(key).evaluate().isNotEmpty) return;
    }
  }

  testWidgets('Unit 2 字母页没有字母片、Reading time 有片入口', (tester) async {
    tester.view.physicalSize = const Size(390, 14000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: PepExtrasPage(unitCode: 'Unit 2')),
    );
    await settle(tester, const Key('reading-film-button'));
    expect(find.byKey(const Key('reading-film-button')), findsOneWidget);
    expect(find.byKey(const Key('letters-film-button')), findsNothing);
  });

  testWidgets('Unit 1 两个入口都在', (tester) async {
    tester.view.physicalSize = const Size(390, 14000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: PepExtrasPage(unitCode: 'Unit 1')),
    );
    await settle(tester, const Key('reading-film-button'));
    expect(find.byKey(const Key('letters-film-button')), findsOneWidget);
    expect(find.byKey(const Key('reading-film-button')), findsOneWidget);
  });

  testWidgets('复习与附录页页首有复习单元片入口', (tester) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: PepAppendixPage()));
    await settle(tester, const Key('review-film-button'));
    expect(find.byKey(const Key('review-film-button')), findsOneWidget);
  });
}
