import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/learn_script.dart';
import 'package:lelexue_english/ui/learn_flow_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final scripts = parseLearnScripts(
    File('assets/learn/pep/unit1.json').readAsStringSync(),
  );
  setUp(() => SpeechPlayer.enabled = false);

  Future<void> pump(WidgetTester t, Size size) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: LearnFlowPage(script: scripts[1]!, onComplete: () async {}),
      ),
    );
  }

  testWidgets('EN-T-889：宽屏左图右文，图高约六成', (t) async {
    await pump(t, const Size(1905, 1000));
    final pic = find.byKey(const Key('learn-wide-picture'));
    expect(pic, findsOneWidget);
    final text = find.text(scripts[1]!.screens.first.text);
    expect(text, findsOneWidget);
    expect(t.getCenter(pic).dx, lessThan(t.getCenter(text).dx));
    expect(t.getSize(pic).height, lessThanOrEqualTo(600));
  });

  testWidgets('EN-T-889：窄屏仍是上图下文', (t) async {
    await pump(t, const Size(500, 900));
    expect(find.byKey(const Key('learn-wide-picture')), findsNothing);
  });
}
