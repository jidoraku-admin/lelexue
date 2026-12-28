import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:lelexue_chinese/data/textbook_point_items.dart';
import 'package:lelexue_chinese/domain/textbook_point_adapter.dart';
import 'package:lelexue_chinese/ui/radical_grid_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

// 逐课走查 B1：第四单元第 12 课「字音字形辨认」按钮点了没反应。

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  testWidgets('第 12 课「字音字形辨认」能打开', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final toc = TextbookToc.fromJson(_json('$testVolumeDir/toc.json'));
    ChineseUnitData unit(int n) =>
        ChineseUnitData.fromJson(_json('$testVolumeDir/chinese-unit$n.json'));
    List<WordChainRound> chain(int n) => parseWordChainRounds(
      _json('$testVolumeDir/chinese-unit$n-wordchain-items.json'),
    );
    await t.pumpWidget(
      MaterialApp(
        home: ChineseEntry(
          userId: UserId('walk-l12-u'),
          tocLoader: () async => toc,
          onExit: () {},
          loader: () async => unit(4),
          onAnswer: (_) {},
          storyLoader: (_) async => throw UnimplementedError(),
          wordChainLoader: () async => chain(4),
          masteryLoader: () async => ChineseMastery.fromJson(
            _json('mastery-rules/chinese.json'),
            _json('mastery-rules/chinese-xp.json'),
          ),
          unitLoader: (n) async => unit(n),
          unitWordChainLoader: (n) async => chain(n),
          storage: InMemoryProgressStorage(),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('unit-4')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-12')));
    await t.pumpAndSettle();
    final f = find.byKey(const ValueKey('step-radical'));
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pumpAndSettle();
    // CH-208：第 12 课有足够带拼音的字，字音字形辨认改为「找字」格子。
    expect(find.byType(RadicalGridPage), findsOneWidget);
  });

  test('A1 第 2 课「假」连线与配对池都读 jià（放假的假）', () {
    final point = _json('$testVolumeDir/chinese-g3a-textbook-point-items.json');
    final groups = point['groups'] as List;
    final cl2a1 = groups.firstWhere(
      (g) =>
          g['id'] == 'cl2a1' ||
          (g['items'] as List).any((i) => i['id'] == 'cl2a1'),
    );
    final pairs = [
      for (final i in cl2a1['items'] as List)
        if (i['pairs'] != null) ...(i['pairs'] as List),
    ];
    expect(pairs.firstWhere((p) => p[0] == '假')[1], 'jià');
    final u1 = _json('$testVolumeDir/chinese-unit1.json');
    final cards = (u1['stepB_cardplay']['hand'] as List);
    expect(cards.firstWhere((p) => p['char'] == '假')['pinyin'], 'jià');
  });

  test('A2 「茸」字卡的组词都含「茸」', () {
    final u5 = _json('$testVolumeDir/chinese-learn-unit5.json');
    final words = _find(u5, '茸');
    expect(words, isNotEmpty);
    for (final w in words) {
      expect(w.contains('茸'), isTrue, reason: w);
    }
  });

  test('B2 第八单元近义词替换题能构成练习', () {
    final point = _json('$testVolumeDir/chinese-g3a-textbook-point-items.json');
    final g = (point['groups'] as List).firstWhere(
      (g) => g['id'] == 'synonym-u8',
    );
    final group = parseTextbookPointItems({
      'groups': [g],
    }).single;
    final cfg = buildTextbookPointFillConfig(group, (_) {});
    expect(cfg, isNotNull);
    expect(cfg!.questions.length, 5);
  });
}

List<String> _find(dynamic node, String ch) {
  if (node is Map) {
    if (node.containsKey(ch) && node[ch] is Map && node[ch]['words'] != null) {
      return [for (final w in node[ch]['words'] as List) w as String];
    }
    for (final v in node.values) {
      final r = _find(v, ch);
      if (r.isNotEmpty) return r;
    }
  } else if (node is List) {
    for (final v in node) {
      final r = _find(v, ch);
      if (r.isNotEmpty) return r;
    }
  }
  return const [];
}
