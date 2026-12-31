import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/lesson_play.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:lelexue_english/ui/lesson_play_games.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());
  activityEntryTests();
  test('lesson_play.json 里的游戏编号都已注册', () {
    final m = parseLessonPlay(
      File('assets/data/lesson_play.json').readAsStringSync(),
    );
    expect(m.keys, containsAll([1, 2, 3]));
    for (final ids in m.values) {
      for (final id in ids) {
        expect(lessonPlayGames.containsKey(id), isTrue, reason: id);
      }
    }
    expect(parseLessonPlay('bad'), isEmpty);
  });

  testWidgets('课里「练」区有动手玩入口，点得进游戏', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pumpAndSettle();
    final more = find.byKey(const ValueKey<String>('lesson-1'));
    await tester.ensureVisible(more);
    await tester.ensureVisible(more);
    await tester.pump();
    await tester.tap(more);
    await tester.pumpAndSettle();
    final btn = find.byKey(const ValueKey<String>('play-1-sentence_tap'));
    await tester.scrollUntilVisible(btn, 200);
    expect(btn, findsOneWidget);
    await tester.ensureVisible(btn);
    await tester.pump();
    await tester.tap(btn);
    await tester.pumpAndSettle();
    expect(find.byType(LessonListPage), findsNothing);
  });

  test('六个单元的每一课都在 lesson_play.json 里有动手玩法', () {
    final m = parseLessonPlay(
      File('assets/data/lesson_play.json').readAsStringSync(),
    );
    for (var u = 1; u <= 6; u++) {
      final unit = jsonDecode(
        File('assets/data/pep/unit$u.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final n = (unit['lessons'] as List).length;
      for (var l = 1; l <= n; l++) {
        expect(m[l], isNotEmpty, reason: '单元$u 第$l课没有动手玩法');
      }
    }
  });
}

/// EN-T-511：课本三个活动只在对应单元对应课出现，点得进去。
void activityEntryTests() {
  test('playByUnit：只有第 3 单元第 1 课、第 6 单元第 2 课有课本活动', () {
    final src = File('assets/data/lesson_play.json').readAsStringSync();
    expect(parseLessonPlayForUnit(src, 'unit3'), {
      1: ['listen_do'],
    });
    expect(parseLessonPlayForUnit(src, 'unit6'), {
      2: ['count_parts', 'odd_even'],
    });
    expect(parseLessonPlayForUnit(src, 'unit1'), isEmpty);
    expect(parseLessonPlayForUnit('bad', 'unit3'), isEmpty);
    for (final id in ['listen_do', 'count_parts', 'odd_even']) {
      expect(lessonPlayGames.containsKey(id), isTrue, reason: id);
    }
  });

  for (final (unit, lesson, id) in [
    ('unit3', 1, 'listen_do'),
    ('unit6', 2, 'count_parts'),
    ('unit6', 2, 'odd_even'),
  ]) {
    testWidgets('$unit 第 $lesson 课「更多玩法」里有 $id，点得进去', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: LessonListPage(assetPath: 'assets/data/pep/$unit.json'),
        ),
      );
      await tester.pumpAndSettle();
      final more = find.byKey(ValueKey<String>('lesson-$lesson'));
      await tester.ensureVisible(more);
      await tester.ensureVisible(more);
      await tester.pump();
      await tester.tap(more);
      await tester.pumpAndSettle();
      final btn = find.byKey(ValueKey<String>('play-$lesson-$id'));
      await tester.ensureVisible(btn);
      await tester.pumpAndSettle();
      expect(btn, findsOneWidget);
      await tester.ensureVisible(btn);
      await tester.pump();
      await tester.tap(btn);
      await tester.pumpAndSettle();
      expect(find.byType(LessonListPage), findsNothing);
    });
  }
}
