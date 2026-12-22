// S-66-c：练习页顶部「学/练/闯」标签 390 / 1280 golden（化学最浅底的最差情形，练习环节）。
// 更新基准：flutter test --update-goldens test/widgets/lesson_tabs_golden_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  for (final w in [390, 1280]) {
    testWidgets('golden 学练闯标签 $w', (tester) async {
      await tester.binding.setSurfaceSize(Size(w.toDouble(), 640));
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
      await tester.pump(const Duration(milliseconds: 300));
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/lesson_tabs_$w.png'));
    });
  }
}
