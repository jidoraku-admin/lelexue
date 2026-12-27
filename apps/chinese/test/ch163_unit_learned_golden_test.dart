import 'toc_fixture.dart';
import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/chinese_growth.dart';
import 'package:lelexue_chinese/domain/chinese_progress.dart';
import 'package:lelexue_chinese/domain/lesson_progress.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

// CH-163 golden：单元页顶部「这个单元学了 N / M 课」，0 课 / 部分 / 全部 × 390×844 / 1280×800。

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

// 本用例只拍「学了 N / M 课」：目录去掉 storyFilm，单元页顶部不出「看故事」卡片，
// golden 不随接片变化（卡片本身见 unit_story_film_test）。
final TextbookToc _toc = testTocWithoutStoryFilms();
ChineseUnitData _unit(int n) =>
    ChineseUnitData.fromJson(_json('$testVolumeDir/chinese-unit$n.json'));

Widget _app(ProgressStorage storage) => MaterialApp(
  home: ChineseEntry(
    // 本用例不测单元讲解片栏：用空表，避免影响单元页布局。
    unitFilmLoader: () async => const {},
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

Future<void> _seed(ProgressStorage storage, int learnedLessons) async {
  final repo = ChineseProgressRepository(storage, userId: UserId('ch163-u'));
  for (var i = 1; i <= learnedLessons; i++) {
    await repo.completeStep(1, lessonStepKey(i, chineseLearnStep));
  }
  // 练过：知识图为空时「练」步骤用兜底知识点，给它星级即视为各课都练过。
  final gr = ChineseGrowthRepository(storage, userId: UserId('ch163-u'));
  await gr.save(
    ChineseGrowth(
      states: {'chinese.g3.v1.u01.k900': const KnowledgeState(stars: 3)},
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final m = _toc.lessonsOf(1).length;
  final cases = <String, int>{'zero': 0, 'partial': 2, 'all': m};
  const sizes = <String, Size>{
    '390x844': Size(390, 844),
    '1280x800': Size(1280, 800),
  };
  for (final c in cases.entries) {
    for (final s in sizes.entries) {
      testWidgets('CH-163 golden：${c.key} @${s.key}', (t) async {
        await t.binding.setSurfaceSize(s.value);
        addTearDown(() => t.binding.setSurfaceSize(null));
        final storage = InMemoryProgressStorage();
        await t.runAsync(() => _seed(storage, c.value));
        await t.pumpWidget(_app(storage));
        for (var i = 0; i < 30; i++) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await t.pump(const Duration(milliseconds: 100));
        }
        final label = find.byKey(const ValueKey('unit-learned-count'));
        if (label.evaluate().isEmpty) {
          await t.scrollUntilVisible(label, 200);
          await t.pump(const Duration(milliseconds: 300));
        }
        expect(label, findsOneWidget);
        final n = c.key == 'zero' ? 0 : c.value;
        expect(t.widget<Text>(label).data, unitLearnedLabel(n, m));
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/ch163_unit_learned_${c.key}_${s.key}.png'),
        );
      });
    }
  }
}
