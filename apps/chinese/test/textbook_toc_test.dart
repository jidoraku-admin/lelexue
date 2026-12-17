import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

// S-45-z 真人反馈（2026-12-14）：界面上的单元与课的叫法与课本目录一致；测试环境可全部解锁。

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

ChineseUnitData _unit(int n) =>
    ChineseUnitData.fromJson(_json('assets/tongbian/g3a/chinese-unit$n.json'));

List<WordChainRound> _chain(int n) => parseWordChainRounds(
  _json('assets/tongbian/g3a/chinese-unit$n-wordchain-items.json'),
);

Widget _app({bool unlockAll = false}) => MaterialApp(
  home: ChineseEntry(
    userId: UserId('toc-test'),
    onExit: () {},
    loader: () async => _unit(1),
    onAnswer: (_) {},
    storyLoader: (_) async => throw UnimplementedError(),
    wordChainLoader: () async => _chain(1),
    masteryLoader: () async => ChineseMastery.fromJson(
      _json('mastery-rules/chinese.json'),
      _json('mastery-rules/chinese-xp.json'),
    ),
    unitLoader: (n) async => _unit(n),
    unitWordChainLoader: (n) async => _chain(n),
    storage: InMemoryProgressStorage(),
    unlockAll: unlockAll,
  ),
);

void main() {
  test('课次与课题和课本目录数据（chinese-g3a-unit-chars.json）一致', () {
    final units =
        (_json('../../docs/data/chinese-g3a-unit-chars.json')['units'] as List)
            .cast<Map<String, dynamic>>();
    expect(chineseTextbookLessons.keys.toList(), [1, 2, 3, 4, 5, 6, 7, 8]);
    for (final u in units) {
      final expected = [
        for (final l in (u['lessons'] as List).cast<Map<String, dynamic>>())
          '${l['lesson']} ${l['title']}',
      ];
      final actual = [
        for (final l in chineseTextbookLessons[u['unit']]!)
          '${l.no} ${l.title}',
      ];
      expect(actual, expected, reason: '第 ${u['unit']} 单元');
    }
  });

  test('单元与剧情叫法', () {
    expect(chineseUnitLabel(1), '第一单元');
    expect(chineseUnitLabel(8), '第八单元');
    expect(chineseStoryLabel(1), '第 1 课 大青树下的小学 · 剧情');
    expect(chineseStoryLabel(3), '第 3 课 不懂就要问 · 剧情');
    expect(chineseStoryLabel(4), '第二单元 · 剧情');
    expect(chineseStoryLabel(10), '第八单元 · 剧情');
  });

  testWidgets('入口：单元用课本叫法，单元下列出课次与课题；默认按顺序上锁', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    expect(find.text('第一单元'), findsOneWidget);
    expect(find.text('第二单元 🔒'), findsOneWidget);
    expect(find.text('三年级上册 · 第一单元'), findsOneWidget);
    expect(find.text('第 1 课 大青树下的小学'), findsOneWidget);
    expect(find.text('第 2 课 花的学校'), findsOneWidget);
    expect(find.text('第 3 课 不懂就要问'), findsOneWidget);
    // 剧情入口放进对应课内，单元页不再重复排列（CH-64-b）。
    expect(find.text('第 1 课 大青树下的小学 · 剧情'), findsNothing);
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    expect(find.text('第 1 课 大青树下的小学 · 剧情'), findsOneWidget);
    // 宽屏内容区最大宽 840 居中。
    expect(t.getSize(find.byKey(const ValueKey('content-width'))).width, 840);
  });

  testWidgets('测试环境全部解锁：第二单元可直接进入', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app(unlockAll: true));
    await t.pumpAndSettle();
    expect(find.text('第二单元 🔒'), findsNothing);
    await t.tap(find.byKey(const ValueKey('unit-2')));
    await t.pumpAndSettle();
    expect(find.text('三年级上册 · 第二单元'), findsOneWidget);
    expect(find.text('第 4 课 古诗三首'), findsOneWidget);
    expect(find.text('第二单元 · 剧情'), findsNothing);
    await t.tap(find.byKey(const ValueKey('lesson-4')));
    await t.pumpAndSettle();
    expect(find.text('第二单元 · 剧情'), findsOneWidget);
  });
}
