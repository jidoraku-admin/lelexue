import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/lesson_play.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:lelexue_english/ui/lesson_play_games.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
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
    final more = find.byKey(const ValueKey<String>('more-1'));
    await tester.ensureVisible(more);
    await tester.tap(more);
    await tester.pumpAndSettle();
    final btn = find.byKey(const ValueKey<String>('play-1-sentence_tap'));
    await tester.scrollUntilVisible(btn, 200);
    expect(btn, findsOneWidget);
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
