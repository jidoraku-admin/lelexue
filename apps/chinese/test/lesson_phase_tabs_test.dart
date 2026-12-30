// 课页顶部「学、练、闯」胶囊（共用 LessonPhaseTabs）接入语文：
// 点练页的「学」可切换（半途确认）、锁住/没有的环节点了有提示、unlockAll 不上锁、闯关页高亮闯。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/chinese_progress.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/widgets/widgets.dart' show LessonScaffold;

import 'volume_paths.dart';

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

final _toc = TextbookToc.fromJson(_json('$testVolumeDir/toc.json'));
ChineseUnitData _unit(int n) =>
    ChineseUnitData.fromJson(_json('$testVolumeDir/chinese-unit$n.json'));

Widget _app({required bool unlockAll}) => MaterialApp(
  home: ChineseEntry(
    userId: UserId('tabs-u'),
    tocLoader: () async => _toc,
    onExit: () {},
    loader: () async => _unit(1),
    onAnswer: (_) {},
    storyLoader: (_) async => throw UnimplementedError(),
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
    unitLearnLoader: (_) async => UnitLearn.fromJson(
      _json('$testVolumeDir/chinese-learn-unit1.json'),
    ),
    storage: InMemoryProgressStorage(),
    unlockAll: unlockAll,
  ),
);

int _phase(WidgetTester t) =>
    t.widget<LessonScaffold>(find.byType(LessonScaffold).last).phase;

void main() {
  testWidgets('未学：学页里点练提示先学；本课没有闯关则提示没有', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app(unlockAll: false));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    // 有学习数据且没学：点练习步骤先进学习关（phase 0）。
    await t.tap(find.byKey(const ValueKey('step-match')));
    await t.pumpAndSettle();
    expect(_phase(t), 0);
    await t.tap(find.byKey(const Key('lesson-phase-1')));
    await t.pump();
    expect(find.text('先学一学这一课，练习就开了'), findsOneWidget);
    await t.tap(find.byKey(const Key('lesson-phase-2')));
    await t.pump();
    expect(find.text('这一课暂时没有闯'), findsOneWidget);
  });

  testWidgets('unlockAll：练页点「学」半途先确认，确认后切到学页', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app(unlockAll: true));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('step-match')));
    await t.pumpAndSettle();
    expect(_phase(t), 1);
    expect(find.byKey(const Key('lesson-phase-lock-1')), findsNothing);
    // 还没开始玩：直接切换，不打扰（下面再测玩到一半）。
    // 先配一对，进入「玩到一半」。
    final id = _unit(1).forLesson(1).matchPairs.first.id;
    await t.tap(find.byKey(ValueKey('pair-pick-$id')));
    await t.pump();
    await t.tap(find.byKey(ValueKey('pair-tap-$id')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('lesson-phase-0')));
    await t.pumpAndSettle();
    expect(find.text('要离开吗？'), findsOneWidget);
    await t.tap(find.byKey(const Key('lesson-leave-stay')));
    await t.pumpAndSettle();
    expect(_phase(t), 1);
    await t.tap(find.byKey(const Key('lesson-phase-0')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('lesson-leave-ok')));
    await t.pumpAndSettle();
    expect(_phase(t), 0);
  });
}
