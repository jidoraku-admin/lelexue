import 'package:flutter_test/flutter_test.dart';

import 'package:lelexue_chinese/data/unit_loader.dart';
import 'package:lelexue_chinese/domain/chinese_progress.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/domain/lesson_progress.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

import 'toc_fixture.dart';

// CH-205：正式入口（buildSubjectEntry，默认加载器）下，做完一课配对后「练」灯亮。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> tapKey(WidgetTester t, String k) async {
    await t.ensureVisible(find.byKey(ValueKey(k)));
    await t.tap(find.byKey(ValueKey(k)));
    await t.pumpAndSettle();
  }

  testWidgets('正式入口：全对做完第 1 课字音配对后练灯亮', (t) async {
    await t.binding.setSurfaceSize(const Size(390, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final ChineseUnitData d =
        await t.runAsync(() => loadUnitData(1)) as ChineseUnitData;
    final storage = InMemoryProgressStorage();
    await ChineseProgressRepository(
      storage,
      userId: UserId('ch205-u'),
    ).completeStep(1, lessonStepKey(1, chineseLearnStep));
    await t.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('ch205-u'),
          subject: SubjectCode.chinese,
          onExit: () {},
          tocLoader: testTocLoader,
          storage: storage,
        ),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await t.pump();
    }
    await t.pumpAndSettle();
    await tapKey(t, 'lesson-1');
    expect(find.byKey(const ValueKey('step-match')), findsOneWidget);
    await tapKey(t, 'step-match');
    for (final p in d.forLesson(1).matchPairs) {
      await tapKey(t, 'left-${p.id}');
      await tapKey(t, 'right-${p.id}');
    }
    expect(find.text('全部配对完成！'), findsOneWidget);
    final close = find.byKey(const Key('lesson-close'));
    if (close.evaluate().isNotEmpty) {
      await t.tap(close);
    } else {
      await t.pageBack();
    }
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('step-match-done')), findsOneWidget);
    await tapKey(t, 'lesson-back');
    expect(find.byKey(const ValueKey('light-练-on')), findsOneWidget);
  });
}
