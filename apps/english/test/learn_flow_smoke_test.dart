import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/learn_script.dart';
import 'package:lelexue_english/ui/learn_flow_page.dart';
import 'package:shared/widgets/widgets.dart';

/// EN-T-326：「学」页 390/1280 冒烟——有进度游标、无溢出、逐屏走到小检查。
void main() {
  final scripts = parseLearnScripts(
    File('assets/learn/pep/unit1.json').readAsStringSync(),
  );
  setUp(() => SpeechPlayer.enabled = false);

  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    testWidgets('学页 ${size.width.toInt()} 宽：进度游标在、逐屏无溢出', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(home: LearnFlowPage(script: scripts[1]!)),
      );
      expect(find.byType(LessonScaffold), findsOneWidget);
      var guard = 0;
      while (find.byKey(const Key('learn-option-0')).evaluate().isEmpty &&
          guard++ < 40) {
        await t.tap(find.byKey(const Key('learn-next')));
        await t.pump();
        expect(t.takeException(), isNull);
      }
      expect(find.byKey(const Key('learn-option-0')), findsOneWidget);
    });
  }
}
