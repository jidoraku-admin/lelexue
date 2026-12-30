import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/ui/learn_page.dart';
import 'package:material_ui/material_ui.dart';

import 'volume_paths.dart';

/// CH-220：360×640 小屏上，「学」页内容比屏高时有「往下滑，还有」提示，
/// 滑到底提示消失，最后的内容完整露出、不被底栏盖住。
void main() {
  testWidgets('360×480：内容超出时出现往下滑提示，滑到底后消失', (t) async {
    final unit = UnitLearn.fromJson(
      jsonDecode(
        File('$testVolumeDir/chinese-learn-unit1.json').readAsStringSync(),
      ) as Map<String, dynamic>,
    );
    await t.binding.setSurfaceSize(const Size(360, 480));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(lesson: unit.forLesson(1)!, onComplete: () {}),
      ),
    );
    await t.pump();
    await t.pump();
    // 第一屏有图、目标和讲解，在 360×480 上明显高于可视区（超出 ≥32，不只是底部留白）。
    expect(find.byKey(const ValueKey('learn-more-hint')), findsOneWidget);

    await t.drag(
      find.byKey(const ValueKey('learn-screen-0')),
      const Offset(0, -2000),
    );
    await t.pump();
    await t.pump();
    expect(find.byKey(const ValueKey('learn-more-hint')), findsNothing);

    // 底栏三个按钮都在屏内、可点。
    for (final k in ['learn-prev', 'learn-skip', 'learn-next']) {
      final r = t.getRect(find.byKey(ValueKey(k)));
      expect(r.bottom, lessThanOrEqualTo(480), reason: k);
      expect(r.left, greaterThanOrEqualTo(0), reason: k);
      expect(r.right, lessThanOrEqualTo(360), reason: k);
    }
  });

  testWidgets('内容没超屏（只有底部留白可滑）时不显示提示（CH-223）', (t) async {
    final unit = UnitLearn.fromJson(
      jsonDecode(
        File('$testVolumeDir/chinese-learn-unit1.json').readAsStringSync(),
      ) as Map<String, dynamic>,
    );
    await t.binding.setSurfaceSize(const Size(360, 1600));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(lesson: unit.forLesson(1)!, onComplete: () {}),
      ),
    );
    await t.pump();
    await t.pump();
    expect(find.byKey(const ValueKey('learn-more-hint')), findsNothing);
  });
}
