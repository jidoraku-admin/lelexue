import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/story_loader.dart';
import 'package:lelexue_chinese/domain/lesson_progress.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:lelexue_chinese/ui/lesson_lights.dart' show chineseDareStep;
import 'package:lelexue_chinese/ui/story_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

// 「闯」＝本课挂的剧情章读完：只有挂了剧情的课有这盏灯；没有的课不画灯、不计入完成。

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

ChineseUnitData _unit(int n) =>
    ChineseUnitData.fromJson(_json('$testVolumeDir/chinese-unit$n.json'));

/// 第一单元第 3 课摘掉剧情，模拟「这一课没有对应游戏」。
TextbookToc _tocWithoutStoryOnLesson3() {
  final j = _json('$testVolumeDir/toc.json');
  final lessons = ((j['units'] as List).first as Map)['lessons'] as List;
  (lessons[2] as Map)['stories'] = <int>[];
  return TextbookToc.fromJson(j);
}

Widget _app(ProgressStorage storage) => MaterialApp(
  home: ChineseEntry(
    userId: UserId('dare-u'),
    tocLoader: () async => _tocWithoutStoryOnLesson3(),
    onExit: () {},
    loader: () async => _unit(1),
    onAnswer: (_) {},
    storyLoader: (c) async =>
        StoryChapter(chapter: c, lesson: 'x', lines: const ['第一句', '第二句']),
    wordChainLoader: () async => parseWordChainRounds(
      _json('$testVolumeDir/chinese-unit1-wordchain-items.json'),
    ),
    masteryLoader: () async => ChineseMastery.fromJson(
      _json('mastery-rules/chinese.json'),
      _json('mastery-rules/chinese-xp.json'),
    ),
    unitLoader: (n) async => _unit(n),
    unitWordChainLoader: (n) async => parseWordChainRounds(
      _json('$testVolumeDir/chinese-unit$n-wordchain-items.json'),
    ),
    storage: storage,
  ),
);

void main() {
  testWidgets('有剧情的课有「闯」灯，没有剧情的课不画灯', (t) async {
    await t.binding.setSurfaceSize(const Size(1280, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app(InMemoryProgressStorage()));
    await t.pumpAndSettle();
    Finder lamp(int lesson, String n) => find.descendant(
      of: find.byKey(ValueKey('lesson-lights-$lesson')),
      matching: find.byKey(ValueKey('light-$n-off')),
    );
    expect(lamp(1, '闯'), findsOneWidget);
    expect(lamp(2, '闯'), findsOneWidget);
    expect(lamp(3, '闯'), findsNothing); // 没有剧情：不画灯
    expect(lamp(3, '学'), findsOneWidget);
    expect(lamp(3, '练'), findsOneWidget);
  });

  testWidgets('读完本课剧情：闯灯亮并写入 lesson<N>.dare；不影响课完成判定', (t) async {
    await t.binding.setSurfaceSize(const Size(1280, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app(InMemoryProgressStorage()));
    await t.pumpAndSettle();
    await t.tap(
      find.descendant(
        of: find.byKey(const ValueKey('lesson-lights-2')),
        matching: find.byKey(const ValueKey('lamp-tap-闯')),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byType(StoryPage), findsOneWidget);
    // 两句：继续 → 最后一句点结束
    await t.tap(find.text('继续'));
    await t.pumpAndSettle();
    final finish = find.byWidgetPredicate(
      (w) => w is Text && (w.data == '完成' || (w.data ?? '').startsWith('去用一用')),
    );
    await t.tap(finish.first);
    await t.pumpAndSettle();
    // 读完后可能接着进入词卡拖拼：退回课列表再看灯。
    while (find.byType(StoryPage).evaluate().isNotEmpty ||
        find.byKey(const ValueKey('lesson-lights-2')).evaluate().isEmpty) {
      t.state<NavigatorState>(find.byType(Navigator).first).pop();
      await t.pumpAndSettle();
    }
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('lesson-lights-2')),
        matching: find.byKey(const ValueKey('light-闯-on')),
      ),
      findsOneWidget,
    );
    // 别的课的灯不受影响
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('lesson-lights-1')),
        matching: find.byKey(const ValueKey('light-闯-off')),
      ),
      findsOneWidget,
    );
  });

  test('课完成只看学与练：闯不计入，已完成的课不会退回', () {
    expect(
      lessonFinished(
        learned: true,
        practiced: true,
        challenged: false,
        workshopEnabled: false,
      ),
      isTrue,
    );
    expect(lessonStepKey(2, chineseDareStep), 'lesson2.dare');
  });
}
