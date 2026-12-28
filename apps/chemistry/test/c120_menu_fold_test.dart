// C-IN-120 ③：课菜单同标题去重、入口超过 6 个折叠、推荐下一步、展开/收起。
// 更新基准：flutter test --update-goldens test/c120_menu_fold_test.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/widgets/lx_ui.dart';

import 'support/units_without_story_films.dart';
import 'support/unlocked_storage.dart';

Future<void> _open(WidgetTester tester, ProgressStorage storage) async {
  await tester.pumpWidget(
    MaterialApp(
      home: buildSubjectEntry(
        userId: UserId('u-fold'),
        storage: storage,
        subject: SubjectCode.chemistry,
        onExit: () {},
      ),
    ),
  );
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

double _top(Element e) =>
    (e.renderObject! as RenderBox).localToGlobal(Offset.zero).dy;

void main() {
  late ProgressStorage storage;
  setUp(() async {
    storage = await unlockedStorage(UserId('u-fold'));
  });

  for (final w in [390, 1280]) {
    testWidgets('u01.l2 折叠菜单宽 $w', (tester) async {
      tester.view.physicalSize = Size(w.toDouble(), w == 390 ? 844 : 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // 本用例只拍课菜单折叠：单元清单去掉 storyFilm，单元页顶部不出「看故事」卡片，
      // 截图不随接片变化（卡片本身见 unit_story_film_test）。
      useUnitsWithoutStoryFilms(tester);
      await _open(tester, storage);
      await findInEntry(tester, find.byKey(const Key('chem-lesson-u01.l2')));
      const more = Key('chem-lesson-u01.l2-more');
      await findInEntry(
        tester,
        find.byKey(const Key('chem-lesson-u01.l2-recommend')),
      );
      expect(
        find.byKey(const Key('chem-lesson-u01.l2-recommend')),
        findsOneWidget,
      );
      final moreBtn = find.descendant(
        of: find.byKey(more),
        matching: find.textContaining('更多练习（'),
      );
      expect(moreBtn, findsOneWidget);
      expect(find.text('收起'), findsNothing);
      await expectLater(
        find.byType(Scaffold).first,
        matchesGoldenFile('goldens/c120_fold_closed_$w.png'),
      );
      await tester.tap(moreBtn);
      await tester.pumpAndSettle();
      expect(find.text('收起'), findsOneWidget);
      expect(moreBtn, findsNothing);
      await expectLater(
        find.byType(Scaffold).first,
        matchesGoldenFile('goldens/c120_fold_open_$w.png'),
      );
      for (
        var i = 0;
        i < 40 && tester.getCenter(find.text('收起')).dy > 700;
        i++
      ) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('收起'));
      await tester.pumpAndSettle();
      expect(find.text('收起'), findsNothing);
      expect(moreBtn, findsOneWidget);
    });
  }

  // 同标题入口去重：u01.l1、u04.l3、u05.l1 各课内每个入口标题只出现一次。
  testWidgets('同标题入口在 u01.l1、u04.l3、u05.l1 只出现一次', (tester) async {
    tester.view.physicalSize = const Size(390, 30000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _open(tester, storage);
    await findInEntry(tester, find.byKey(const Key('chem-lesson-u01.l1')));
    for (var i = 0; i < 80; i++) {
      final more = find.textContaining('更多练习（');
      if (more.evaluate().isEmpty) break;
      await tester.tap(more.first, warnIfMissed: false);
      await tester.pumpAndSettle();
    }
    final headerRe = RegExp(r'^chem-lesson-u\d+\.[a-z0-9]+$');
    final headers = <String, double>{};
    for (final e in find.byWidgetPredicate((w) {
      final k = w.key;
      return k is ValueKey<String> && headerRe.hasMatch(k.value);
    }).evaluate()) {
      headers[(e.widget.key as ValueKey<String>).value] = _top(e);
    }
    final order = headers.keys.toList()
      ..sort((a, b) => headers[a]!.compareTo(headers[b]!));
    for (final id in ['u01.l1', 'u04.l3', 'u05.l1']) {
      final key = 'chem-lesson-$id';
      expect(headers.containsKey(key), isTrue, reason: '$key 应已渲染');
      final top = headers[key]!;
      final idx = order.indexOf(key);
      final bottom = idx + 1 < order.length
          ? headers[order[idx + 1]]!
          : double.infinity;
      final labels = <String>[];
      for (final e
          in find
              .descendant(of: find.byType(LxCard), matching: find.byType(Text))
              .evaluate()
              .toSet()) {
        final t = e.widget as Text;
        final dy = _top(e);
        if (dy > top && dy < bottom && t.data != null) labels.add(t.data!);
      }
      expect(labels, isNotEmpty, reason: '$id 应有入口');
      expect(
        labels.toSet().length,
        labels.length,
        reason: '$id 入口标题重复：$labels',
      );
    }
  });
}
