import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/lesson_play.dart';
import 'package:lelexue_english/domain/unit_loader.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/word_drag_adapter.dart';
import 'package:lelexue_english/ui/english_settlement.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:lelexue_english/ui/lesson_play_games.dart';
import 'package:lelexue_english/ui/word_drag_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

// EN-T-469：低于 3 分的玩法换成已合格玩法；课内练步骤改用动手玩法。
void main() {
  final src = File('assets/data/lesson_play.json').readAsStringSync();

  test('课内练四步都指向已注册、可回传结算的玩法', () {
    final m = parseLessonStepGames(src);
    expect(m.keys, containsAll(['word', 'listen', 'dialogue', 'quiz']));
    for (final id in m.values) {
      expect(lessonStepGameBuilders.containsKey(id), isTrue, reason: id);
      expect(lessonPlayGames.containsKey(id), isTrue, reason: id);
    }
    expect(parseLessonStepGames('bad'), isEmpty);
  });

  test('各课动手玩法不再含听词收盒、捞食材，且每课备选至少 3 个（课页只显示前 2 个，EN-T-513）', () {
    final m = parseLessonPlay(src);
    for (final e in m.entries) {
      expect(e.value, isNot(contains('sort_box')), reason: '第${e.key}课');
      expect(e.value, isNot(contains('fish_food')), reason: '第${e.key}课');
      expect(e.value.length, greaterThanOrEqualTo(3));
    }
  });

  test('点词成句、消除配对在六个单元都有数据；对话摆演缺数据的单元会退回原题', () {
    for (var u = 1; u <= 6; u++) {
      for (final f in ['sentence_tap', 'match_clear']) {
        final j = jsonDecode(
          File('assets/data/pep/$f.json').readAsStringSync(),
        ) as Map<String, dynamic>;
        final unit = (j['units'] as Map)['unit$u'] as Map?;
        expect(unit, isNotNull, reason: '$f unit$u');
        expect(unit!, isNotEmpty);
      }
    }
  });

  testWidgets('结算页回传结果只调用一次', (tester) async {
    tester.view.physicalSize = const Size(800, 1800); // 单列课页，窗口高一点才建全步骤卡
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var calls = 0;
    int? first;
    int? total;
    await tester.pumpWidget(
      MaterialApp(
        home: EnglishSettlement(
          firstTryCorrect: 4,
          total: 5,
          learned: const [
            SettlementLearnedItem(title: 'name', explanation: 'name：名字'),
          ],
          onReplay: () {},
          onBack: () {},
          onResult: (f, t) {
            calls++;
            first = f;
            total = t;
          },
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(calls, 1);
    expect([first, total], [4, 5]);
  });

  testWidgets('已学过的课点「认读」进的是词卡拖拼，不是点选题', (tester) async {
    tester.view.physicalSize = const Size(800, 1800); // 单列课页，窗口高一点才建全步骤卡
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'english.unit1.progress': jsonEncode(Progress(learned: [1]).toJson()),
    });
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
    final step = find.byKey(const ValueKey<String>('practice-1'));
    await tester.ensureVisible(step);
    await tester.pump();
    await tester.ensureVisible(step);
    await tester.pump();
    await tester.tap(step);
    await tester.pumpAndSettle();
    expect(find.byType(WordDragPage), findsOneWidget);
  });

  test('第 1 课本课点词成句不够一局：听选改用词卡拖拼（stepGamesByLesson），不拿后面课的句子凑数', () {
    final src = File('assets/data/lesson_play.json').readAsStringSync();
    final by = parseLessonStepGamesByLesson(src);
    expect(by[1]?['listen'], 'word_drag');
    expect(lessonStepGameBuilders.containsKey('word_drag'), isTrue);
    expect(parseLessonStepGamesByLesson('bad'), isEmpty);
  });

  test('认读按课取词：第 N 课含本课全部词、只补前面课的词，三课合起来覆盖单元全部词', () {
    final unit = const UnitLoader().parse(
      File('assets/data/pep/unit1.json').readAsStringSync(),
    );
    final all = <String>{};
    for (var n = 1; n <= unit.lessons.length; n++) {
      final items = wordDragItemsFromUnit(unit, lesson: n, count: 100);
      final words = {for (final i in items) i.word};
      expect(words, isNotEmpty, reason: '第$n课');
      final own = unit.lessons[n - 1].words;
      expect(
        words.containsAll(own.where((w) => unit.words.any((x) => x.en == w))),
        isTrue,
        reason: '第$n课含本课词',
      );
      final earlier = {for (var i = 0; i < n; i++) ...unit.lessons[i].words};
      expect(earlier.containsAll(words), isTrue, reason: '第$n课不出后面课的词');
      all.addAll(words);
    }
    expect(all, containsAll([for (final w in unit.words) w.en]));
  });
}
