// CH-259：课后题要点、交叉填字、园地知识卡、文字找茬四种页面，在手机小屏（360×640）、常见屏（390×844）
// 和电脑（1905×840）都能渲染、不报错（含布局溢出）、能滚到底、能点退出。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/after_class_items.dart';
import 'package:lelexue_chinese/data/garden_cards.dart';
import 'package:lelexue_chinese/data/spot_items.dart';
import 'package:lelexue_chinese/ui/after_class_page.dart';
import 'package:lelexue_chinese/ui/crossword_page.dart';
import 'package:lelexue_chinese/ui/garden_cards_page.dart';
import 'package:lelexue_chinese/ui/spot_page.dart';
import 'package:material_ui/material_ui.dart';

import 'volume_paths.dart';

Map<String, dynamic> _json(String f) =>
    jsonDecode(File('$testVolumeDir/$f').readAsStringSync())
        as Map<String, dynamic>;

const _sizes = <String, Size>{
  '360x640': Size(360, 640),
  '390x844': Size(390, 844),
  '1905x840': Size(1905, 840),
};

Future<void> _scrollAll(WidgetTester t) async {
  final sc = find.byType(Scrollable);
  if (sc.evaluate().isEmpty) return;
  for (var i = 0; i < 30; i++) {
    await t.drag(sc.first, const Offset(0, -400), warnIfMissed: false);
    await t.pump();
  }
  for (var i = 0; i < 30; i++) {
    await t.drag(sc.first, const Offset(0, 400), warnIfMissed: false);
    await t.pump();
  }
}

void main() {
  final lessons = parseAfterClassItems(_json('chinese-after-class-items.json'));
  final gardens = parseGardenCards(_json('chinese-garden-cards.json'));
  final spots = parseSpotItems(_json('chinese-spot-items.json'));

  for (final e in _sizes.entries) {
    testWidgets('CH-259 ${e.key}：课后题要点页每课都能渲染并滚动', (t) async {
      await t.binding.setSurfaceSize(e.value);
      addTearDown(() => t.binding.setSurfaceSize(null));
      expect(lessons, isNotEmpty);
      for (final l in lessons) {
        var exited = false;
        await t.pumpWidget(
          MaterialApp(
            home: AfterClassPage(
              lesson: l,
              onPractice: l.group.items.isEmpty ? null : () {},
              onExit: () => exited = true,
            ),
          ),
        );
        await t.pump();
        await _scrollAll(t);
        expect(t.takeException(), isNull, reason: '第 ${l.lesson} 课');
        await t.tap(find.byTooltip('退出'));
        expect(exited, isTrue, reason: '第 ${l.lesson} 课退出');
      }
    });

    testWidgets('CH-259 ${e.key}：园地知识卡页每单元都能渲染并滚动', (t) async {
      await t.binding.setSurfaceSize(e.value);
      addTearDown(() => t.binding.setSurfaceSize(null));
      expect(gardens.length, 8);
      for (final g in gardens) {
        var exited = false;
        await t.pumpWidget(
          MaterialApp(
            home: GardenCardsPage(
              garden: g,
              onPractice: () {},
              onExit: () => exited = true,
            ),
          ),
        );
        await t.pump();
        await _scrollAll(t);
        expect(t.takeException(), isNull, reason: '第 ${g.unit} 单元');
        await t.tap(find.byTooltip('退出'));
        expect(exited, isTrue, reason: '第 ${g.unit} 单元退出');
      }
    });

    testWidgets('CH-259 ${e.key}：文字找茬每篇都能渲染并滚动', (t) async {
      await t.binding.setSurfaceSize(e.value);
      addTearDown(() => t.binding.setSurfaceSize(null));
      for (final u in {for (final p in spots) p.unit}) {
        await t.pumpWidget(
          MaterialApp(
            home: SpotPage(
              passages: [
                for (final p in spots)
                  if (p.unit == u) p,
              ],
              onAnswer: (_) {},
              onExit: () {},
            ),
          ),
        );
        await t.pump();
        await _scrollAll(t);
        expect(t.takeException(), isNull, reason: '第 $u 单元');
      }
    });

    testWidgets('CH-259 ${e.key}：交叉填字能渲染并滚动', (t) async {
      await t.binding.setSurfaceSize(e.value);
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(
        MaterialApp(
          home: CrosswordPage(
            words: const ['春天', '天空', '花开', '开心', '心情', '情人'],
            onAnswer: (_) {},
          ),
        ),
      );
      await t.pump();
      await _scrollAll(t);
      expect(t.takeException(), isNull);
    });
  }
}
