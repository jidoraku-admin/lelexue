// C-IN-120 ③：课菜单同标题去重、入口超过 6 个折叠、推荐下一步、展开/收起。
// 更新基准：flutter test --update-goldens test/c120_menu_fold_test.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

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

void main() {
  late ProgressStorage storage;
  setUp(() async {
    storage = await unlockedStorage(UserId('u-fold'));
  });

  for (final w in [390, 1280]) {
    testWidgets('u04.l1 折叠菜单宽 $w', (tester) async {
      tester.view.physicalSize = Size(w.toDouble(), w == 390 ? 844 : 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _open(tester, storage);
      await findInEntry(tester, find.byKey(const Key('chem-lesson-u04.l1')));
      const more = Key('chem-lesson-u04.l1-more');
      await findInEntry(
          tester, find.byKey(const Key('chem-lesson-u04.l1-recommend')));
      expect(
        find.byKey(const Key('chem-lesson-u04.l1-recommend')),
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
      for (var i = 0;
          i < 40 && tester.getCenter(find.text('收起')).dy > 700;
          i++) {
        await tester.drag(
            find.byType(Scrollable).first, const Offset(0, -300));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('收起'));
      await tester.pumpAndSettle();
      expect(find.text('收起'), findsNothing);
      expect(moreBtn, findsOneWidget);
    });
  }
}
