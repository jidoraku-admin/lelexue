// CH-264：学页朗读按钮在手机宽与宽屏下一致——26 课每一屏都有喇叭；有录音的可点（第 15 课第 6 屏无录音置灰）。
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/ui/learn_page.dart';

import 'volume_paths.dart';

void main() {
  for (final size in [const Size(390, 844), const Size(1905, 840)]) {
    testWidgets('CH-264 学页朗读按钮：26 课每屏都有喇叭、有录音的都可点（$size）', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final out = <String>[];
      for (var u = 1; u <= 8; u++) {
        final unit = UnitLearn.fromJson(
          jsonDecode(
            File('$testVolumeDir/chinese-learn-unit$u.json').readAsStringSync(),
          ) as Map<String, dynamic>,
        );
        for (final l in unit.lessons) {
          var withSp = 0, enabled = 0;
          for (var i = 0; i < l.screens.length; i++) {
            await t.pumpWidget(
              MaterialApp(
                home: LearnPage(
                  key: UniqueKey(),
                  lesson: l,
                  startScreen: i,
                  onComplete: () {},
                  onSpeak: (_) {},
                ),
              ),
            );
            await t.pump();
            final f = find.byKey(const ValueKey('learn-speaker'));
            if (f.evaluate().isNotEmpty) {
              withSp++;
              if (t.widget<IconButton>(f).onPressed != null) enabled++;
            }
          }
          out.add(
            withSp == l.screens.length &&
                    // 第 15 课第 6 屏只读「蒲」，pu2 还没有录音，喇叭按设计置灰（CH-260）。
                    enabled == (l.lesson == 15 ? withSp - 1 : withSp)
                ? 'L${l.lesson} ok'
                : 'L${l.lesson} NO speaker=$withSp enabled=$enabled of ${l.screens.length}',
          );
        }
      }
      expect(out, hasLength(26));
      expect(
        out.where((e) => e.contains('NO')),
        isEmpty,
        reason: out.join('\n'),
      );
    });
  }
}
