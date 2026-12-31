import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'support/unlocked_storage.dart';

// C-IN-3：单元动画入口可从 buildSubjectEntry 到达。
final Map<String, ProgressStorage> _storage = {};

void main() {
  setUp(() async {
    _storage['u-anim-1'] = await unlockedStorage(UserId('u-anim-1'));
  });

  testWidgets('首页有第 2–7 单元动画入口，点击后进入动画页', (tester) async {
    tester.view.physicalSize = const Size(800, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('u-anim-1'),
          storage: _storage['u-anim-1'],
          subject: SubjectCode.chemistry,
          onExit: () {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    // 动画入口现在在各单元页顶部（科目页 → 单元页）：第 2–7 单元各有一个，共 6 个。
    var count = 0;
    for (var n = 2; n <= 7; n++) {
      await findInEntry(tester, find.byKey(Key('chem-unit-$n-animation')));
      expect(find.textContaining('看动画 · '), findsOneWidget, reason: '第 $n 单元');
      count++;
      await tester.tap(find.byIcon(Icons.arrow_back_rounded).last);
      await tester.pumpAndSettle();
    }
    expect(count, 6);
    await findInEntry(tester, find.text('看动画 · 氧气的助燃性与制取'));
    await tester.tap(find.text('看动画 · 氧气的助燃性与制取'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('氧气的助燃性与制取'), findsWidgets);
    expect(find.textContaining('氧博士'), findsWidgets);
    // C-IN-86：跳过/完成后进统一结算页。
    await tester.tap(find.byKey(const Key('unit-anim-skip')));
    await tester.pump();
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });
}
