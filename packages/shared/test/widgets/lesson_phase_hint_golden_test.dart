// S-80-b：点未解锁的「闯」后提示气泡与当前药丸高亮的 golden（360×640 与 1280×900）。
// 更新基准：flutter test --update-goldens test/widgets/lesson_phase_hint_golden_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  for (final s in [const Size(360, 640), const Size(1280, 900)]) {
    testWidgets('golden 学练闯提示 ${s.width.toInt()}', (tester) async {
      tester.view.devicePixelRatio = 1;
      await tester.binding.setSurfaceSize(s);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: UiTokens.theme(),
        home: LessonScaffold(
          subject: 'chemistry',
          title: '练习',
          onClose: () {},
          phase: 1,
          step: 2,
          total: 5,
          body: const SizedBox.shrink(),
        ),
      ));
      await tester.tap(find.byKey(const Key('lesson-phase-2')));
      await tester.pump(const Duration(milliseconds: 500));
      await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
              'goldens/lesson_phase_hint_${s.width.toInt()}.png'));
      await tester.pump(LessonPhaseStrip.hintDuration);
      await tester.pump();
    });
  }
}
