import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/ui/pep_extras_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-830/832：字母页（Letters and sounds）每页的练习——sounds（B 类）、read（A 类）。
void main() {
  final d = jsonDecode(
    File('assets/learn/pep/letters.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final pages = (d['pages'] as List).cast<Map<String, dynamic>>();
  final idmap = jsonDecode(
    File('assets/data/pep/kp-idmap.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final known = {
    for (final e in idmap['map'] as List) e['serviceId'] as String,
  };
  const suspect = {
    'bag',
    'cab',
    'dig',
    'lab',
    'led',
    'am',
    'gab',
    "o'clock",
    'win',
    'yo-yo',
  };

  test('每页 sounds ≥ 字母数题、read 5 题（3 题+2 道备用），选项不重复，答案在选项里', () {
    for (final p in pages) {
      final prac = (p['practice'] as List).cast<Map<String, dynamic>>();
      final sounds = prac.where((q) => q['kind'] == 'sounds').toList();
      final read = prac.where((q) => q['kind'] == 'read').toList();
      expect(sounds.length, (p['letters'] as List).length, reason: p['pageId']);
      expect(read.length, 5, reason: p['pageId']);
      expect(read.where((q) => q['backup'] == true).length, 2);
      expect(read.map((q) => q['prompt']).toSet().length, 5);
      for (final q in prac) {
        final o = (q['options'] as List).cast<String>();
        expect(o.toSet().length, o.length, reason: '${q['prompt']}');
        expect(q['answer'] as int, inInclusiveRange(0, o.length - 1));
      }
      final kp = p['kp'] as Map<String, dynamic>;
      expect(known, containsAll([kp['sounds'], kp['read']]));
    }
  });

  test('听首音题不用存疑词（等换好音频再用）', () {
    for (final p in pages) {
      for (final q in (p['listenFirstSound'] as List)) {
        expect(
          suspect.contains((q['word'] as String).toLowerCase()),
          isFalse,
          reason: '${p['pageId']} ${q['word']}',
        );
      }
    }
  });

  test('页内练习首答记到 v1 知识点，同一题只记第一次', () {
    final pr = Progress();
    final now = DateTime(2026, 12, 30);
    const kp = 'english.g3.v1.u01.k017';
    expect(pr.recordPageItem('u1-letters:letter-p0', kp, false, now), isTrue);
    expect(pr.recordPageItem('u1-letters:letter-p0', kp, true, now), isFalse);
    expect(pr.attemptsV1.length, 1);
    expect(pr.attemptsV1.single.correct, isFalse);
    expect(pr.attemptsV1.single.knowledgePointId, kp);
  });

  testWidgets('字母页点选项后，首答写进进度并回调保存', (tester) async {
    (rootBundle as CachingAssetBundle).clear();
    SpeechPlayer.enabled = false;
    tester.view.physicalSize = const Size(390, 9000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final pr = Progress();
    var saved = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: PepExtrasPage(
          unitCode: 'Unit 1',
          progress: pr,
          onProgress: () async => saved++,
        ),
      ),
    );
    for (var i = 0; i < 25; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      if (find.byKey(const Key('letter-p4-option-0')).evaluate().isNotEmpty) {
        break;
      }
    }
    await tester.tap(find.byKey(const Key('letter-p4-option-0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('letter-q0-option-0')));
    await tester.pump();
    expect(saved, 2);
    final ids = pr.attemptsV1.map((a) => a.knowledgePointId).toList();
    expect(ids, ['english.g3.v1.u01.k018', 'english.g3.v1.u01.k017']);
  });

  testWidgets('还没有音频的词只显示文字，不做可点的发音按钮', (tester) async {
    (rootBundle as CachingAssetBundle).clear();
    SpeechPlayer.enabled = false;
    tester.view.physicalSize = const Size(390, 9000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: PepExtrasPage(unitCode: 'Unit 6')),
    );
    for (var i = 0; i < 25; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      if (find.text('yes').evaluate().isNotEmpty) break;
    }
    final idx = jsonDecode(
      File('assets/audio/audio_index.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    for (final w in ['vat', 'won', 'yum', 'zig']) {
      if (idx.containsKey(w)) continue;
      expect(find.widgetWithText(Chip, w), findsOneWidget, reason: w);
    }
    expect(find.widgetWithText(Chip, 'yes'), findsNothing);
  });
}
