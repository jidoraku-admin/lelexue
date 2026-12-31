// CH-257：课页的「配对消除 · 字与拼音」只列本课生字的，不再把整单元的都列在每一课。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/textbook_point_adapter.dart';
import 'package:lelexue_chinese/data/story_loader.dart';
import 'package:flutter/services.dart';
import 'package:lelexue_chinese/data/textbook_point_items.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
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
    unitLearnLoader: (n) async =>
        UnitLearn.fromJson(_json('$testVolumeDir/chinese-learn-unit$n.json')),
  ),
);

Future<void> _settle(WidgetTester t) async {
  await t.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 900)),
  );
  await t.pumpAndSettle();
}

Set<String> _seenPointKeys() => {
  for (final e
      in find
          .byWidgetPredicate(
            (w) =>
                w.key is ValueKey &&
                '${(w.key as ValueKey).value}'.startsWith(
                  'lesson-point-match-',
                ),
          )
          .evaluate())
    '${(e.widget.key as ValueKey).value}'.substring(
      'lesson-point-match-'.length,
    ),
};

void main() {
  final groups = parseTextbookPointItems(
    _json('$testVolumeDir/chinese-textbook-point-items.json'),
  );

  test('CH-257 字与拼音连线组都能认出是哪一课，且课属于该单元', () {
    for (final g in groups.where((g) => g.id.startsWith('char-link-'))) {
      final lesson = pointGroupLesson(g);
      expect(lesson, isNotNull, reason: g.id);
      expect(
        _toc.lessonsOf(g.unit).map((l) => l.no),
        contains(lesson),
        reason: '${g.id} 的课不在第 ${g.unit} 单元',
      );
    }
    expect(
      pointGroupLesson(groups.firstWhere((g) => g.id == 'word-link-u2')),
      isNull,
    );
  });

  testWidgets('CH-257 课页只列本课生字的字与拼音连线', (t) async {
    await t.binding.setSurfaceSize(const Size(1905, 6000));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.runAsync(() async {
      for (final k in textbookPointAssetKeys()) {
        try {
          await rootBundle.loadString(k);
        } catch (_) {}
      }
    });
    for (final c in const [
      [2, 5],
      [2, 6],
      [2, 7],
    ]) {
      final l = _toc.lessonsOf(c[0]).firstWhere((x) => x.no == c[1]);
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(_app());
      await _settle(t);
      await t.tap(find.byKey(ValueKey('unit-${c[0]}')), warnIfMissed: false);
      await _settle(t);
      await t.tap(
        find.descendant(
          of: find.byKey(ValueKey('lesson-${c[1]}')),
          matching: find.text(l.label),
        ),
        warnIfMissed: false,
      );
      await _settle(t);
      await _settle(t);
      expect(find.byKey(const ValueKey('lesson-back')), findsOneWidget);
      // 同类的配对消除收在一个可展开的分组里：先展开再数。
      final group = find.byKey(const ValueKey('lesson-point-match-group'));
      if (group.evaluate().isNotEmpty) {
        await t.ensureVisible(group);
        await t.tap(group);
        await _settle(t);
      }
      expect(_seenPointKeys()..remove('group'), {
        for (final g in groups)
          if (g.id.startsWith('char-link-') && pointGroupLesson(g) == c[1])
            g.id,
      }, reason: '第 ${c[1]} 课');
    }
  });
}
