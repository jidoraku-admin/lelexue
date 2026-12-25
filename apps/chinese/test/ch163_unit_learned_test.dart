import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/chinese_progress.dart';
import 'package:lelexue_chinese/domain/lesson_progress.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

// CH-163：单元页顶部「这个单元学了 N / M 课」。

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

final _toc = TextbookToc.fromJson(_json('$testVolumeDir/toc.json'));
ChineseUnitData _unit(int n) =>
    ChineseUnitData.fromJson(_json('$testVolumeDir/chinese-unit$n.json'));

Widget _app(ProgressStorage storage) => MaterialApp(
  home: ChineseEntry(
    userId: UserId('ch163-u'),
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
    storage: storage,
  ),
);

void main() {
  test('说法与英语同口径，不含倒计时、落后、排名', () {
    expect(unitLearnedLabel(0, 4), '这个单元学了 0 / 4 课');
    for (final bad in ['还剩', '落后', '排名']) {
      expect(unitLearnedLabel(2, 4), isNot(contains(bad)));
    }
  });

  test('课学完：学、练、闯都过；闯关入口关闭时学且练过即算', () {
    bool f(bool a, bool b, bool c, bool w) => lessonFinished(
      learned: a,
      practiced: b,
      challenged: c,
      workshopEnabled: w,
    );
    expect(f(false, false, false, true), isFalse); // 0 课
    expect(f(true, true, false, true), isFalse); // 部分
    expect(f(true, false, false, false), isFalse);
    expect(f(true, true, true, true), isTrue); // 全部
    expect(f(true, true, false, false), isTrue);
  });

  testWidgets('单元页顶部显示：新用户 0 / M；只学未练不计入', (t) async {
    await t.binding.setSurfaceSize(const Size(390, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final storage = InMemoryProgressStorage();
    final m = _toc.lessonsOf(1).length;
    await t.pumpWidget(_app(storage));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('unit-banner')), findsOneWidget);
    final label = find.byKey(const ValueKey('unit-learned-count'));
    expect(label, findsOneWidget);
    expect(t.widget<Text>(label).data, unitLearnedLabel(0, m));

    final repo = ChineseProgressRepository(storage, userId: UserId('ch163-u'));
    await repo.completeStep(1, 'match');
    await t.pumpWidget(_app(storage));
    await t.pumpAndSettle();
    expect(t.widget<Text>(label).data, unitLearnedLabel(0, m));
  });
}
