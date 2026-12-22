// CH-90 第二批：找字、配对、短文圈句 的冒烟测试（390、1280 宽）：能打开、不空白，找字能玩到结束。
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/reading_session.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/ui/match_page.dart';
import 'package:lelexue_chinese/ui/passage_circle_page.dart';
import 'package:lelexue_chinese/ui/radical_grid_page.dart';
import 'package:material_ui/material_ui.dart';

import 'volume_paths.dart';

Map<String, dynamic> _json(String name) =>
    jsonDecode(File('$testVolumeDir/$name').readAsStringSync())
        as Map<String, dynamic>;

ChineseUnitData _unit() =>
    ChineseUnitData.fromJson(_json('chinese-unit1.json'));

const _sizes = <String, Size>{'390': Size(390, 844), '1280': Size(1280, 800)};

void _expectNotBlank(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  final texts = tester
      .widgetList<Text>(find.byType(Text))
      .where(
        (t) => (t.data ?? t.textSpan?.toPlainText() ?? '').trim().isNotEmpty,
      );
  expect(texts, isNotEmpty, reason: '整屏没有任何文字');
  final taps = find.byWidgetPredicate(
    (w) => w is InkWell || w is GestureDetector || w is Draggable,
  );
  expect(taps, findsWidgets, reason: '没有任何可操作控件');
}

void _smoke(String name, Widget Function() build) {
  for (final e in _sizes.entries) {
    testWidgets('$name @${e.key} 能打开且不空白', (tester) async {
      tester.view.physicalSize = e.value;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: build()));
      await tester.pump();
      _expectNotBlank(tester);
    });
  }
}

void main() {
  _smoke('找字', () {
    final u = _unit();
    return RadicalGridPage(
      config: buildFallingConfig(u, (_) {}),
      question: u.fallingQuestion,
      random: Random(1),
    );
  });
  _smoke('配对', () => MatchPage(config: buildMatchConfig(_unit(), (_) {})));
  _smoke(
    '短文圈句',
    () => PassageCirclePage(
      data: ReadingData.fromJson(
        _json('chinese-unit1.json')['stepD_reading'] as Map<String, dynamic>,
      ),
      onAnswer: (_) {},
    ),
  );

  for (final e in _sizes.entries) {
    testWidgets('找字 @${e.key} 全部选对后触发完成', (tester) async {
      tester.view.physicalSize = e.value;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final u = _unit();
      final cfg = buildFallingConfig(u, (_) {});
      var done = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: RadicalGridPage(
            config: cfg,
            question: u.fallingQuestion,
            random: Random(1),
            onComplete: () => done++,
          ),
        ),
      );
      for (final t in cfg.targets) {
        final f = find.byKey(ValueKey('pick-${t.id}'));
        await tester.ensureVisible(f);
        await tester.tap(f);
        await tester.pump();
      }
      expect(done, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
