import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/unit_lessons_done.dart';
import 'package:material_ui/material_ui.dart';

// C-IN-103：单元页顶部「这个单元学了 N / M 课」golden（0 课、部分、全部学完；手机与网页两种尺寸）。
void main() {
  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    final tag = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('单元页已学进度 golden $tag', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepaintBoundary(
          key: const Key('shot'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    UnitLessonsDone(done: 0, total: 3),
                    UnitLessonsDone(done: 1, total: 3),
                    UnitLessonsDone(done: 3, total: 3),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('这个单元学了 0 / 3 课'), findsOneWidget);
      expect(find.text('这个单元学了 1 / 3 课'), findsOneWidget);
      expect(find.text('这个单元学了 3 / 3 课'), findsOneWidget);
      await expectLater(
        find.byKey(const Key('shot')),
        matchesGoldenFile('goldens/unit_lessons_done_$tag.png'),
      );
    });
  }
}
