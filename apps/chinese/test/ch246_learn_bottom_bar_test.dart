// 学页内容区不被底部按钮遮住：宽屏（1280×720）和手机（360×640）都一样。
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/ui/learn_page.dart';

import 'volume_paths.dart';

void main() {
  for (final size in const [Size(1280, 720), Size(360, 640)]) {
    testWidgets('学页字卡屏：内容区底边不低于底栏顶边，上一屏次要、下一屏主按钮 @${size.width.toInt()}', (
      t,
    ) async {
      final unit = UnitLearn.fromJson(
        jsonDecode(
          File('$testVolumeDir/chinese-learn-unit1.json').readAsStringSync(),
        ) as Map<String, dynamic>,
      );
      await t.binding.setSurfaceSize(size);
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(
        MaterialApp(
          home: LearnPage(lesson: unit.forLesson(1)!, onComplete: () {}),
        ),
      );
      await t.tap(find.byKey(const ValueKey('learn-next')));
      await t.pumpAndSettle();
      final scroll = t.getRect(find.byKey(const ValueKey('learn-scroll-1')));
      final next = t.getRect(find.byKey(const ValueKey('learn-next')));
      final prev = t.getRect(find.byKey(const ValueKey('learn-prev')));
      expect(scroll.bottom, lessThanOrEqualTo(next.top), reason: '内容区压到底栏');
      expect(prev.top, next.top);
      expect(next.width, greaterThan(prev.width), reason: '主按钮比次按钮宽');
      expect(find.byKey(const ValueKey('learn-skip')), findsOneWidget);
      // 末屏不再显示「跳到要点」。
      await t.tap(find.byKey(const ValueKey('learn-skip')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('learn-skip')), findsNothing);
      expect(find.byKey(const ValueKey('learn-finish')), findsOneWidget);
    });
  }
}
