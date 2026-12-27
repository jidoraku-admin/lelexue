import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:lelexue_english/ui/pep_appendix_page.dart';
import 'package:lelexue_english/ui/unit_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show UnitTile;
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-352：从单元列表的入口进入「复习与附录」，学到 Revision 4 页、6 首歌曲、6 首歌谣、6 句表达法、26 个字母。
void main() {
  testWidgets('入口 → 复习与附录：4 页 Revision、6 首歌曲、6 首歌谣、6 句表达法、26 个字母', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(900, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: PepAppendixPage()));
    await tester.pumpAndSettle();
    expect(find.text('复习与附录'), findsOneWidget);

    Future<void> open(String id) async {
      final s = find.byKey(Key('appendix-section-$id'));
      await tester.scrollUntilVisible(s, 200);
      await tester.ensureVisible(s);
      await tester.pumpAndSettle();
      await tester.tap(s);
      await tester.pumpAndSettle();
    }

    Future<void> close(String id) async {
      final s = find.byKey(Key('appendix-section-$id'));
      await tester.ensureVisible(s);
      await tester.pumpAndSettle();
      await tester.tap(s);
      await tester.pumpAndSettle();
    }

    await open('revision');
    for (var i = 1; i <= 4; i++) {
      expect(
        find.byKey(Key('revision-r$i'), skipOffstage: false),
        findsOneWidget,
      );
    }
    expect(find.text('This is for you.', skipOffstage: false), findsWidgets);
    expect(find.text("What's this?", skipOffstage: false), findsWidgets);

    await close('revision');
    await open('songs');
    for (var i = 1; i <= 6; i++) {
      expect(find.byKey(Key('song-$i'), skipOffstage: false), findsOneWidget);
    }
    await close('songs');
    await open('chants');
    for (var i = 1; i <= 6; i++) {
      expect(find.byKey(Key('chant-$i'), skipOffstage: false), findsOneWidget);
    }
    await close('chants');
    await open('expressions');
    for (var i = 1; i <= 6; i++) {
      expect(
        find.byKey(Key('expression-$i'), skipOffstage: false),
        findsOneWidget,
      );
    }
    await close('expressions');
    await open('alphabet');
    for (final c in 'abcdefghijklmnopqrstuvwxyz'.split('')) {
      expect(
        find.byKey(Key('alphabet-$c'), skipOffstage: false),
        findsOneWidget,
      );
    }
    // 附录 6 整表顺序题：答对后出现解释。
    // 选项已按题固定洗牌：依次点选直到答对。
    for (var i = 0; i < 4; i++) {
      final opt = find.byKey(Key('abc-q0-option-$i'));
      if (opt.evaluate().isEmpty) break;
      await tester.ensureVisible(opt);
      await tester.pumpAndSettle();
      await tester.tap(opt);
      await tester.pumpAndSettle();
      if (find.textContaining('答对了').evaluate().isNotEmpty) break;
    }
    expect(find.textContaining('答对了'), findsOneWidget);
  });

  testWidgets('单元页不再挂「复习与附录」（全书附录在册首页，EN-T-582）', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(900, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit4.json'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('open-pep-appendix')),
      findsNothing,
    );
  });

  testWidgets('册首页有「全书复习与附录」入口（EN-T-582）', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(700, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: UnitListPage()));
    for (var i = 0; i < 100 && find.byType(UnitTile).evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      find.byKey(const ValueKey<String>('open-pep-appendix')),
      findsOneWidget,
    );
    expect(find.text('全书复习与附录'), findsOneWidget);
  });
}
