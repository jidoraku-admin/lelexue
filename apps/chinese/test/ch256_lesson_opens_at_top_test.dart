// CH-256 回归：从单元页底部点进末几课（第 7、19、26 课），课页要从顶部开始（课名、返回键可见），
// 不能停在中间。手机小屏 360×640、常见屏 390×844 都测。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/story_loader.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

import 'volume_paths.dart';

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

final _toc = TextbookToc.fromJson(_json('$testVolumeDir/toc.json'));
ChineseUnitData _unit(int n) =>
    ChineseUnitData.fromJson(_json('$testVolumeDir/chinese-unit$n.json'));
List<WordChainRound> _chain(int n) => parseWordChainRounds(
  _json('$testVolumeDir/chinese-unit$n-wordchain-items.json'),
);
ChineseMastery _mastery() => ChineseMastery.fromJson(
  _json('mastery-rules/chinese.json'),
  _json('mastery-rules/chinese-xp.json'),
);

Widget _app() => MaterialApp(
  home: ChineseEntry(
    userId: UserId('ch256'),
    tocLoader: () async => _toc,
    onExit: () {},
    loader: () async => _unit(1),
    onAnswer: (_) {},
    storyLoader: (c) async =>
        StoryChapter(chapter: c, lesson: 'x', lines: const ['第一句', '第二句']),
    wordChainLoader: () async => _chain(1),
    masteryLoader: () async => _mastery(),
    unitLoader: (n) async => _unit(n),
    unitWordChainLoader: (n) async => _chain(n),
    storage: InMemoryProgressStorage(),
    unlockAll: true,
  ),
);

Future<bool> _reveal(WidgetTester t, Finder f, {double alignment = 0.3}) async {
  if (f.evaluate().isNotEmpty) {
    await Scrollable.ensureVisible(f.evaluate().first, alignment: alignment);
    await t.pump();
    return true;
  }
  try {
    await t.scrollUntilVisible(
      f,
      200,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 60,
    );
    await t.pump();
    await Scrollable.ensureVisible(f.evaluate().first, alignment: alignment);
    await t.pump();
    return true;
  } catch (_) {
    return false;
  }
}

Future<void> _settle(WidgetTester t) async {
  await t.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 900)),
  );
  await t.pumpAndSettle();
}

void main() {
  for (final e in const {
    '360x640': Size(360, 640),
    '390x844': Size(390, 844),
  }.entries) {
    testWidgets('CH-256 ${e.key}：从单元页底部点进末几课，课页从顶部开始', (t) async {
      await t.binding.setSurfaceSize(e.value);
      addTearDown(() => t.binding.setSurfaceSize(null));
      for (final c in const [
        [2, 7],
        [6, 19],
        [8, 26],
      ]) {
        final l = _toc.lessonsOf(c[0]).firstWhere((x) => x.no == c[1]);
        await t.pumpWidget(const SizedBox());
        await t.pumpWidget(_app());
        await _settle(t);
        await _reveal(t, find.byKey(ValueKey('unit-${c[0]}')));
        await t.tap(find.byKey(ValueKey('unit-${c[0]}')), warnIfMissed: false);
        await _settle(t);
        var opened = false;
        for (final al in const [0.3, 0.1, 0.6, 0.0, 0.9]) {
          final k = find.byKey(ValueKey('lesson-${c[1]}'));
          if (!await _reveal(t, k, alignment: al)) continue;
          await t.pump(const Duration(milliseconds: 300));
          await _reveal(t, k, alignment: al);
          await t.tap(
            find.descendant(of: k, matching: find.text(l.label)),
            warnIfMissed: false,
          );
          await _settle(t);
          if (find.text('‹ 回到课列表').evaluate().isEmpty &&
              k.evaluate().isNotEmpty) {
            await t.tapAt(t.getTopLeft(k) + const Offset(40, 24));
            await t.pumpAndSettle();
          }
          if (find.text('‹ 回到课列表').evaluate().isNotEmpty) {
            opened = true;
            break;
          }
        }
        expect(opened, isTrue, reason: '第 ${c[1]} 课点不开');
        final title = find.byKey(const ValueKey('lesson-title'));
        expect(title, findsOneWidget, reason: '第 ${c[1]} 课课页没有从顶部开始');
        expect(t.getTopLeft(title).dy, greaterThanOrEqualTo(0));
        expect(find.text('‹ 回到课列表'), findsOneWidget);
      }
    });
  }
}
