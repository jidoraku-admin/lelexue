import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/learn_pictures.dart';
import 'package:lelexue_english/domain/learn_script.dart';
import 'package:lelexue_english/domain/word_art_index.dart';
import 'package:lelexue_english/ui/explain_screens.dart';
import 'package:lelexue_english/ui/learn_flow_page.dart';
import 'package:lelexue_english/ui/word_icon.dart';
import 'package:material_ui/material_ui.dart';

/// 「学」页和讲解页：代词、be 动词等抽象词不配图；mum、dad 用彩色插画；
/// 页头写课名、进度写「第 N / M 屏」；宽屏图高不超过屏高的 34%。
void main() {
  setUp(() => SpeechPlayer.enabled = false);

  test('抽象词不配图，具体词照配', () {
    for (final w in ['This', 'is', 'my', 'your', 'you', 'I', 'am', 'What']) {
      expect(isNoPictureWord(w), isTrue, reason: w);
    }
    for (final w in ['mum', 'dad', 'apple', 'grandma']) {
      expect(isNoPictureWord(w), isFalse, reason: w);
    }
    final v = explainScreenVisual(
      'This is my mum. You are my friend.',
      Icons.info,
    );
    expect(v.words.map((e) => e.toLowerCase()), isNot(contains('this')));
    expect(v.words.map((e) => e.toLowerCase()), isNot(contains('my')));
    expect(v.words.map((e) => e.toLowerCase()), contains('mum'));
  });

  test('mum、dad 不再用黑色小人图标，改用彩色插画', () {
    expect(wordIcon('mum'), isNull);
    expect(wordIcon('dad'), isNull);
    expect(wordArtAssetFor('mum'), isNotNull);
    expect(wordArtAssetFor('dad'), isNotNull);
  });

  test('学页配图取词时跳过抽象词', () {
    final scripts = parseLearnScripts(
      File('assets/learn/pep/unit2.json').readAsStringSync(),
    );
    for (final sc in scripts.values) {
      for (final s in sc.screens) {
        for (final a in learnPictureAssets(s, sc.lessonId)) {
          final slug = a.split('/').last.replaceAll('.svg', '');
          expect(noPictureWords.contains(slug), isFalse, reason: '$a');
        }
      }
    }
  });

  testWidgets('学页页头写课名，进度单位是屏，宽屏图高不超过屏高 34%', (t) async {
    t.view.physicalSize = const Size(1905, 840);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final scripts = parseLearnScripts(
      File('assets/learn/pep/unit1.json').readAsStringSync(),
    );
    await t.pumpWidget(MaterialApp(home: LearnFlowPage(script: scripts[1]!)));
    await t.pump();
    expect(find.textContaining('Unit 1 · Lesson 1'), findsWidgets);
    expect(find.textContaining('屏'), findsWidgets);
    expect(find.textContaining('题'), findsNothing);
    final h = t
        .getSize(
          find.descendant(
            of: find.byKey(const Key('learn-scene-image')),
            matching: find.byType(AspectRatio),
          ),
        )
        .height;
    expect(h, lessThanOrEqualTo(840 * 0.34 + 0.5));
  });
}
