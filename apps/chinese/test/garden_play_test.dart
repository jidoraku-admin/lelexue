import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

// CH-131：课后题要点、语文园地两个入口，从课内「练」点进去一路玩到结算。
// 每个入口单独成文件：数据经 rootBundle 异步加载，同文件内第二个用例会被前一个用例的假时钟缓存卡住。

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

final _toc = TextbookToc.fromJson(_json('$testVolumeDir/toc.json'));
ChineseUnitData _unit(int n) =>
    ChineseUnitData.fromJson(_json('$testVolumeDir/chinese-unit$n.json'));
List<WordChainRound> _chain(int n) => parseWordChainRounds(
  _json('$testVolumeDir/chinese-unit$n-wordchain-items.json'),
);

void main() {
  for (final e in {'step-garden': 'garden-practice'}.entries) {
    testWidgets('CH-131：从课内「练」进 ${e.key}，能玩到结算', (t) async {
      await t.runAsync(() async {
        for (final n in ['after-class-items', 'garden-cards']) {
          for (final k in [
            'packages/lelexue_chinese/$testVolumeDir/chinese-g3a-$n.json',
            '$testVolumeDir/chinese-g3a-$n.json',
          ]) {
            try {
              await rootBundle.loadString(k);
            } catch (_) {}
          }
        }
      });
      await t.binding.setSurfaceSize(const Size(900, 2400));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(
        MaterialApp(
          home: ChineseEntry(
            userId: UserId('play-${e.key}-u'),
            tocLoader: () async => _toc,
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
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('lesson-1')));
      await t.pumpAndSettle();
      final f = find.byKey(ValueKey(e.key));
      // 园地、课后题数据经 rootBundle 真实 IO 加载，等到入口出现再点。
      for (var i = 0; i < 20 && f.evaluate().isEmpty; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await t.pump();
      }
      expect(f, findsOneWidget);
      await t.ensureVisible(f);
      await t.tap(f);
      await t.pumpAndSettle();
      final go = find.byKey(ValueKey(e.value));
      await t.ensureVisible(go);
      await t.tap(go);
      await t.pumpAndSettle();
      // CH-136 ③：园地练习是读音/做法题，提示语不再写「填进空缺处的词」。
      expect(find.text('读一读题目，选出正确的答案'), findsWidgets);
      expect(find.textContaining('填进空缺处'), findsNothing);
      var attempt = 0;
      while (find.byKey(const ValueKey('session-summary')).evaluate().isEmpty &&
          attempt < 400) {
        final cont = find.byKey(const ValueKey('feedback-continue'));
        if (cont.evaluate().isNotEmpty) {
          await t.tap(cont);
          await t.pumpAndSettle();
          continue;
        }
        final opts = find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith('sf-option-'),
        );
        final n = opts.evaluate().length;
        await t.tap(opts.at(attempt++ % n));
        await t.pumpAndSettle();
      }
      expect(find.byKey(const ValueKey('session-summary')), findsOneWidget);
    });
  }
}
