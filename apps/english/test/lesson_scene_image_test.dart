import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/learn_pictures.dart';
import 'package:lelexue_english/domain/learn_script.dart';
import 'package:lelexue_english/ui/learn_flow_page.dart';
import 'package:material_ui/material_ui.dart';

/// 课图：18 课都有图文件；课卡头图与「学」第 1 屏用它，窄屏宽屏按原比例不裁。
void main() {
  setUp(() => SpeechPlayer.enabled = false);

  test('18 课课图文件都在，课号换算对', () {
    expect(lessonSceneIds.length, 18);
    for (final id in lessonSceneIds) {
      expect(File(lessonSceneAsset(id)!).existsSync(), isTrue, reason: id);
    }
    expect(File(lessonSceneAsset('u1-a', learn: true)!).existsSync(), isTrue);
    expect(lessonSceneId('unit3', 2), 'u3-b');
    expect(lessonSceneId('unit7', 1), isNull);
  });

  for (final size in const [Size(390, 844), Size(1905, 840)]) {
    testWidgets('学第 1 屏用课图 ${size.width.toInt()}', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final scripts = parseLearnScripts(
        File('assets/learn/pep/unit4.json').readAsStringSync(),
      );
      await t.pumpWidget(MaterialApp(home: LearnFlowPage(script: scripts[2]!)));
      await t.pump();
      final img = find.byKey(const Key('learn-scene-image'));
      expect(img, findsOneWidget);
      final box = t.getSize(
        find.descendant(of: img, matching: find.byType(AspectRatio)),
      );
      expect(box.width / box.height, closeTo(960 / 400, 0.01));
      expect(t.takeException(), isNull);
    });
  }
}
