// CH-86 要求页 04：配对消除页面测试（规则测试沿用 match_session_test / falling_group_test）。

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/ui/pair_eliminate_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';

import 'volume_paths.dart';

ChineseUnitData _unit(int n) => ChineseUnitData.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-unit$n.json').readAsStringSync())
      as Map<String, dynamic>,
);

void _big(WidgetTester t) {
  t.view.physicalSize = const Size(800, 4000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  for (final n in [1, 2]) {
    testWidgets('字音：拖到一起消除，全消除后出结算（unit$n）', (tester) async {
      _big(tester);
      final data = _unit(n);
      final got = <GameAnswer>[];
      final spoken = <String>[];
      var completed = 0;
      final pairs = data.matchPairs.length;
      await tester.pumpWidget(
        MaterialApp(
          home: PairEliminatePage(
            mode: PairMode.pinyin,
            matchConfig: buildMatchConfig(data, got.add),
            onSpeak: spoken.add,
            onComplete: () => completed++,
          ),
        ),
      );
      expect(find.byType(Draggable<int>), findsNWidgets(pairs));
      if (pairs > 1) {
        // 先配错一次：弹开，卡片数不变。
        await tester.tap(
          find.byKey(ValueKey('pair-pick-${data.matchPairs[0].id}')),
        );
        await tester.pump();
        await tester.tap(
          find.byKey(ValueKey('pair-tap-${data.matchPairs[1].id}')),
        );
        await tester.pump();
        expect(find.byKey(const ValueKey('pair-bounce')), findsOneWidget);
        expect(find.byType(Draggable<int>), findsNWidgets(pairs));
        expect(got.last.correct, isFalse);
      }
      var left = pairs;
      for (final p in data.matchPairs) {
        final from = tester.getCenter(
          find.byKey(ValueKey('pair-char-${p.id}')),
        );
        final to = tester.getCenter(find.byKey(ValueKey('pair-py-${p.id}')));
        final g = await tester.startGesture(from);
        await g.moveTo(to);
        await g.up();
        await tester.pumpAndSettle();
        left--;
        expect(find.byType(Draggable<int>), findsNWidgets(left));
      }
      expect(find.byKey(const ValueKey('session-result')), findsOneWidget);
      expect(completed, 1);
      expect(spoken.length, pairs);
    });

    testWidgets('找字：点一个同偏旁连消，全消除出结算（unit$n）', (tester) async {
      _big(tester);
      final data = _unit(n);
      final got = <GameAnswer>[];
      final c = buildFallingConfig(data, got.add);
      await tester.pumpWidget(
        MaterialApp(
          home: PairEliminatePage(
            mode: PairMode.radical,
            fallingConfig: c,
            question: data.fallingQuestion,
          ),
        ),
      );
      if (c.distractors.isNotEmpty) {
        final d = c.distractors.first;
        await tester.tap(find.byKey(ValueKey('find-${d.id}')));
        await tester.pump();
        expect(find.byKey(ValueKey('find-${d.id}')), findsOneWidget);
        expect(got.last.correct, isFalse);
      }
      final first = c.targets.first;
      await tester.tap(find.byKey(ValueKey('find-${first.id}')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      for (final t in c.targets.where((t) => t.hint == first.hint)) {
        expect(find.byKey(ValueKey('find-${t.id}')), findsNothing);
      }
      for (final t in c.targets) {
        final f = find.byKey(ValueKey('find-${t.id}'));
        if (f.evaluate().isNotEmpty) {
          await tester.tap(f);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
        }
      }
      expect(find.byKey(const ValueKey('session-result')), findsOneWidget);
    });
  }

  testWidgets('销毁页面后无遗留 timer', (tester) async {
    _big(tester);
    final c = buildFallingConfig(_unit(1), (_) {});
    await tester.pumpWidget(
      MaterialApp(
        home: PairEliminatePage(mode: PairMode.radical, fallingConfig: c),
      ),
    );
    await tester.tap(find.byKey(ValueKey('find-${c.targets.first.id}')));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
