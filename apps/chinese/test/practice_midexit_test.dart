import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/chinese_growth.dart';
import 'package:lelexue_chinese/domain/chinese_progress.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

// CH-66-b（设计第 5 节）：练习随时可停，中途退出不丢已答对的进度（沿用单元进度存储）。

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  testWidgets('字音配对答对一对后中途退出：成长记录已落盘，该步骤仍未完成', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final toc = TextbookToc.fromJson(_json('$testVolumeDir/toc.json'));
    final unit = ChineseUnitData.fromJson(
      _json('$testVolumeDir/chinese-unit1.json'),
    );
    final chain = parseWordChainRounds(
      _json('$testVolumeDir/chinese-unit1-wordchain-items.json'),
    );
    final storage = InMemoryProgressStorage();
    await t.pumpWidget(
      MaterialApp(
        home: ChineseEntry(
          userId: UserId('midexit-u'),
          tocLoader: () async => toc,
          onExit: () {},
          loader: () async => unit,
          onAnswer: (_) {},
          storyLoader: (_) async => throw UnimplementedError(),
          wordChainLoader: () async => chain,
          masteryLoader: () async => ChineseMastery.fromJson(
            _json('mastery-rules/chinese.json'),
            _json('mastery-rules/chinese-xp.json'),
          ),
          unitLoader: (n) async => unit,
          unitWordChainLoader: (n) async => chain,
          storage: storage,
          unlockAll: true,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    final p = unit.forLesson(1).matchPairs.first;
    await t.tap(find.byKey(const ValueKey('step-match')));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(ValueKey('left-${p.id}')));
    await t.tap(find.byKey(ValueKey('left-${p.id}')));
    await t.ensureVisible(find.byKey(ValueKey('right-${p.id}')));
    await t.tap(find.byKey(ValueKey('right-${p.id}')));
    await t.pumpAndSettle();
    // 中途退出（不做完）。
    await t.tap(find.byKey(const Key('lesson-close')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('step-match-todo')), findsOneWidget);
    final g = await ChineseGrowthRepository(
      storage,
      userId: UserId('midexit-u'),
    ).load();
    expect(g.states, isNotEmpty);
    final steps = (await ChineseProgressRepository(
      storage,
      userId: UserId('midexit-u'),
    ).load(1)).completedSteps;
    expect(steps, isNot(contains('lesson1.match')));
  });
}
