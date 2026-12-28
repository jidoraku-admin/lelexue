import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/learn/learn_data.dart';
import 'package:lelexue_chemistry/learn/learn_progress.dart';
import 'package:lelexue_chemistry/slices/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/widgets/lx_ui.dart';

// 线上 360×640 走查：「学」里嵌入的小播放器自带「上一步/下一步」，和外层「上一屏/下一屏」
// 叠在一起容易点错。嵌入时小播放器按钮改叫「上一幕/下一幕/重播」，且不出现「完成」。
void main() {
  testWidgets('学页动画屏：小播放器按钮与外层「上一屏/下一屏」措辞不同、不叠', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final lib = parseLearnUnit(
      File('assets/rj/g9a/learn/unit01.json').readAsStringSync(),
    );
    final lesson = lib['u01.l2']!;
    final progress = LearnProgress(
      storage: InMemoryProgressStorage(),
      userId: UserId('u-embed'),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: LearnPage(lesson: lesson, title: '课题 2', progress: progress),
      ),
    );
    await tester.pump();
    var seen = 0;
    for (var i = 0; i < lesson.screens.length; i++) {
      if (find.byKey(const Key('unit-anim-next')).evaluate().isNotEmpty ||
          find.byKey(const Key('heat-tube-next')).evaluate().isNotEmpty) {
        seen++;
        expect(find.text('上一步'), findsNothing);
        expect(find.text('下一步'), findsNothing);
        expect(find.text('重看'), findsNothing);
        expect(find.text('下一幕'), findsOneWidget);
        expect(find.byKey(const Key('unit-anim-done')), findsNothing);
        // 外层导航仍在屏内，且与小播放器按钮不重叠。
        final outer = tester.getRect(find.byKey(const Key('learn-next')));
        final inner = tester.getRect(find.text('下一幕'));
        expect(outer.overlaps(inner), isFalse);
        expect(outer.bottom <= 640, isTrue);
      }
      final next = find.byKey(const Key('learn-next'));
      if (next.evaluate().isEmpty) break;
      if (tester.widget<LxButton>(next).onPressed == null) break;
      await tester.tap(next);
      await tester.pump();
    }
    expect(seen, greaterThan(0));
  });
}
