// CH-141：字音连线反馈条/碎片拼词不跳动、点连线标题可区分、学习页按钮横排。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/textbook_point_items.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/domain/textbook_point_adapter.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/ui/fragment_word_page.dart';
import 'package:lelexue_chinese/ui/learn_page.dart';
import 'package:lelexue_chinese/ui/match_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LessonProgressBar;

import 'volume_paths.dart';

void main() {
  testWidgets('①字音连线：点错出现反馈条，列表位置不变', (t) async {
    final data = ChineseUnitData.fromJson(
      jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    final n = data.matchPairs.length;
    await t.binding.setSurfaceSize(const Size(480, 900));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: MatchPage(
          config: buildMatchConfig(data, (_) {}),
          rightOrder: List<int>.generate(n, (i) => n - 1 - i),
        ),
      ),
    );
    final a = data.matchPairs[0];
    final b = data.matchPairs[1];
    final probe = find.byKey(ValueKey('left-${a.id}'));
    await t.ensureVisible(probe);
    await t.pump();
    final slot0 = t.getSize(find.byKey(const ValueKey('match-feedback-slot')));
    await t.tap(probe);
    await t.ensureVisible(find.byKey(ValueKey('right-${b.id}')));
    final rightB = find.byKey(ValueKey('right-${b.id}'));
    final y0 = t.getTopLeft(rightB).dy;
    await t.tap(rightB);
    await t.pump();
    expect(find.byKey(const ValueKey('match-feedback-sheet')), findsOneWidget);
    expect(t.getTopLeft(rightB).dy, y0);
    expect(t.getSize(find.byKey(const ValueKey('match-feedback-slot'))), slot0);
  });

  testWidgets('②碎片拼词：点一块，碎片与撤回按钮位置不变', (t) async {
    await t.binding.setSurfaceSize(const Size(480, 900));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: FragmentWordPage(
          words: const ['春天', '花开', '山水', '大地', '白云'],
          onAnswer: (_) {},
        ),
      ),
    );
    final pieces = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey &&
          '${(w.key! as ValueKey).value}'.startsWith('frag-piece-'),
    );
    final count = pieces.evaluate().length;
    final before = [
      for (var i = 0; i < count; i++) t.getTopLeft(pieces.at(i)).dy,
    ];
    final undoY = t.getTopLeft(find.byKey(const ValueKey('frag-undo'))).dy;
    await t.tap(pieces.first);
    await t.pump();
    for (var i = 0; i < count; i++) {
      expect(t.getTopLeft(pieces.at(i)).dy, before[i]);
    }
    expect(t.getTopLeft(find.byKey(const ValueKey('frag-undo'))).dy, undoY);
  });

  test('③点连线标题各项不同', () {
    final groups = parseTextbookPointItems(
      jsonDecode(
        File('$testVolumeDir/chinese-textbook-point-items.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>,
    );
    for (var u = 1; u <= 8; u++) {
      final labels = [
        for (final g in pinyinGroups(groups, unit: u)) pointMatchLabel(g),
      ];
      expect(labels.toSet().length, labels.length, reason: '第 $u 单元标题重复');
      // CH-143：按钮窄时会截断，前 8 个字就要能区分。
      final heads = [for (final l in labels) l.characters.take(8).toString()];
      expect(heads.toSet().length, heads.length, reason: '第 $u 单元标题前 8 字重复');
    }
  });

  testWidgets('④学习页按钮横排、顶部不留大块空白', (t) async {
    final unit = UnitLearn.fromJson(
      jsonDecode(
        File('$testVolumeDir/chinese-learn-unit1.json').readAsStringSync(),
      ) as Map<String, dynamic>,
    );
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(lesson: unit.forLesson(1)!, onComplete: () {}),
      ),
    );
    final prev = t.getRect(find.byKey(const ValueKey('learn-prev')));
    final skip = t.getRect(find.byKey(const ValueKey('learn-skip')));
    final next = t.getRect(find.byKey(const ValueKey('learn-next')));
    expect(prev.top, next.top);
    expect(skip.bottom, lessThan(prev.top), reason: '跳到要点在上方，不占底栏');
    expect(next.width, greaterThan(90), reason: '按钮太窄会让文字竖排');
    expect(skip.width, greaterThan(60));
    // CH-143：「跳到要点」一行（高度不超过单行按钮）。
    expect(skip.height, lessThan(60), reason: '跳到要点折成两行');
    // 进度只在页头画一处；内容靠上排，离页头进度条不远。
    final content = t.getTopLeft(find.byKey(const ValueKey('learn-screen-0')));
    final bar = t.getRect(find.byType(LessonProgressBar).first);
    expect(content.dy - bar.bottom, lessThan(100));
    expect(find.byKey(const ValueKey('learn-progress')), findsNothing);
  });

  testWidgets('⑤字音连线：配到结算页，不再叠反馈条盖住底部', (t) async {
    final data = ChineseUnitData.fromJson(
      jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    final n = data.matchPairs.length;
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: MatchPage(
          config: buildMatchConfig(data, (_) {}),
          rightOrder: List<int>.generate(n, (i) => n - 1 - i),
        ),
      ),
    );
    for (final p in data.matchPairs) {
      final l = find.byKey(ValueKey('left-${p.id}'));
      await t.ensureVisible(l);
      await t.tap(l);
      final r = find.byKey(ValueKey('right-${p.id}'));
      await t.ensureVisible(r);
      await t.tap(r);
      await t.pump();
    }
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('session-result')), findsOneWidget);
    // 反馈条在版面里，且在结算内容之上，不盖住底部按钮。
    final sheet = t.getRect(find.byKey(const ValueKey('match-feedback-sheet')));
    final result = t.getRect(find.byKey(const ValueKey('session-result')));
    expect(sheet.bottom, lessThanOrEqualTo(result.top + 0.5));
  });
}
