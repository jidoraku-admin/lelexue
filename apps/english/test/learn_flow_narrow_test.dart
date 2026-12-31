import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/learn_script.dart';
import 'package:lelexue_english/ui/learn_flow_page.dart';
import 'package:material_ui/material_ui.dart';

/// 窄屏（360×640、390×844）：六个单元每一课「学」逐屏走完，无溢出、无异常；长情景句屏也在内。
void main() {
  setUp(() => SpeechPlayer.enabled = false);

  for (final size in const [Size(360, 640), Size(390, 844)]) {
    for (var u = 1; u <= 6; u++) {
      testWidgets(
        '学页 ${size.width.toInt()}×${size.height.toInt()} Unit $u 逐屏无溢出',
        (t) async {
          t.view.physicalSize = size;
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          final scripts = parseLearnScripts(
            File('assets/learn/pep/unit$u.json').readAsStringSync(),
          );
          for (final e in scripts.entries) {
            await t.pumpWidget(
              MaterialApp(home: LearnFlowPage(script: e.value)),
            );
            await t.pump();
            var guard = 0;
            while (find.byKey(const Key('learn-option-0')).evaluate().isEmpty &&
                guard++ < 40) {
              expect(
                t.takeException(),
                isNull,
                reason: 'Unit $u 课 ${e.key} 第 $guard 屏',
              );
              if (find.byKey(const Key('learn-next')).evaluate().isEmpty) break;
              await t.tap(find.byKey(const Key('learn-next')));
              await t.pump();
            }
            expect(t.takeException(), isNull, reason: 'Unit $u 课 ${e.key}');
          }
        },
      );
    }
  }
}
