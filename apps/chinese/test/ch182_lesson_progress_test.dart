import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/chinese_progress.dart';
import 'package:lelexue_chinese/domain/lesson_progress.dart';
import 'package:lelexue_chinese/domain/chinese_growth.dart';
import 'package:lelexue_chinese/domain/knowledge_map.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

// CH-182 ⑤：课卡进度不串课（单元级共用知识点的步骤按课过滤）。

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

final _toc = TextbookToc.fromJson(_json('$testVolumeDir/toc.json'));
ChineseUnitData _unit(int n) =>
    ChineseUnitData.fromJson(_json('$testVolumeDir/chinese-unit$n.json'));

Widget _app(ProgressStorage storage) => MaterialApp(
  home: ChineseEntry(
    userId: UserId('ch182-u'),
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
    knowledgeMapLoader: () async => ChineseKnowledgeMap.fromJson(
      _json('$testVolumeDir/chinese-knowledge-points.json'),
    ),
    unitLoader: (n) async => _unit(n),
    unitWordChainLoader: (n) async => parseWordChainRounds(
      _json('$testVolumeDir/chinese-unit$n-wordchain-items.json'),
    ),
    storage: storage,
  ),
);

void main() {
  test('单元级共用知识点：词语接龙/句中选词/选词迁移不分课', () {
    final kp = ChineseKnowledgeMap.fromJson(
      _json('$testVolumeDir/chinese-knowledge-points.json'),
    );
    for (final s in ['wordchain', 'sentence', 'transfer']) {
      expect(kp.isUnitWide(1, s), isTrue, reason: s);
    }
    expect(kp.isUnitWide(1, 'match'), isFalse);
    expect(const ChineseKnowledgeMap.empty().isUnitWide(1, 'match'), isFalse);
  });

  testWidgets('第 1 课练过词语接龙：第 2 课不跟着变「进行中」', (t) async {
    await t.binding.setSurfaceSize(const Size(390, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final storage = InMemoryProgressStorage();
    await t.runAsync(() async {
      final repo = ChineseProgressRepository(
        storage,
        userId: UserId('ch182-u'),
      );
      await repo.completeStep(1, lessonStepKey(1, 'wordchain'));
      await ChineseGrowthRepository(storage, userId: UserId('ch182-u')).save(
        ChineseGrowth(
          states: {'chinese.g3.v1.u01.k150': const KnowledgeState(stars: 2)},
        ),
      );
    });
    await t.pumpWidget(_app(storage));
    for (var i = 0; i < 30; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
    // 课卡改共用 LessonCard 后，进行中/未开始看学练闯灯：任一灯亮＝已开始。
    bool started(int n) => find
        .descendant(
          of: find.byKey(ValueKey('lesson-lights-$n')),
          matching: find.byWidgetPredicate(
            (w) => w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.endsWith('-on'),
          ),
        )
        .evaluate()
        .isNotEmpty;
    expect(started(1), isTrue);
    expect(started(2), isFalse);
    expect(started(3), isFalse);
  });
}
