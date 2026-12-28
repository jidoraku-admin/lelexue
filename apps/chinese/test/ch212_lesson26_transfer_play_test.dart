import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/chinese_progress.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/domain/lesson_progress.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_tile_adapter.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

// CH-212：第八单元第 4 课（全册第 26 课）举一反三，在 390×844 下从入口点到结算。
Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  testWidgets('第 26 课举一反三 5 题：入口点进，逐题答对到结算', (t) async {
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final toc = TextbookToc.fromJson(_json('$testVolumeDir/toc.json'));
    ChineseUnitData unit(int n) =>
        ChineseUnitData.fromJson(_json('$testVolumeDir/chinese-unit$n.json'));
    final items = wordTileFromUnitRecords(unit(8).forLesson(26).transferFills);
    expect(items.length, 5);

    final storage = InMemoryProgressStorage();
    await ChineseProgressRepository(
      storage,
      userId: UserId('ch212-u'),
    ).completeStep(8, lessonStepKey(26, chineseLearnStep));
    await t.pumpWidget(
      MaterialApp(
        home: ChineseEntry(
          unitFilmLoader: () async => const {},
          unitLearnLoader: (_) async => null,
          tocLoader: () async => toc,
          userId: UserId('ch212-u'),
          onExit: () {},
          loader: () async => unit(1),
          onAnswer: (_) {},
          storyLoader: (_) async => throw UnimplementedError(),
          wordChainLoader: () async => <WordChainRound>[],
          masteryLoader: () async => ChineseMastery.fromJson(
            _json('mastery-rules/chinese.json'),
            _json('mastery-rules/chinese-xp.json'),
          ),
          unitLoader: (n) async => unit(n),
          unitWordChainLoader: (n) async => <WordChainRound>[],
          storage: storage,
          unlockAll: true,
        ),
      ),
    );
    await t.pumpAndSettle();
    Future<void> tapKey(String k) async {
      final f = find.byKey(ValueKey(k));
      var guard = 0;
      while (guard++ < 30 &&
          (f.evaluate().isEmpty ||
              t.getRect(f).bottom > 800 ||
              t.getRect(f).top < 60)) {
        await t.dragFrom(const Offset(195, 600), const Offset(0, -250));
        await t.pumpAndSettle();
      }
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tapKey('unit-8');
    await tapKey('lesson-26');
    await tapKey('step-transfer');
    for (var i = 0; i < items.length; i++) {
      final shown =
          (t.widget(find.byKey(const ValueKey('wt-sentence'))) as Text).data;
      final item = items.firstWhere((x) => x.sentence == shown);
      for (final a in item.answers) {
        await tapKey('wt-word-$a');
      }
      await tapKey('wt-confirm');
    }
    expect(find.byKey(const ValueKey('wt-settlement')), findsOneWidget);
  });
}
