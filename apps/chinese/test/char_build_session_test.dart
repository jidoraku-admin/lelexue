import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/char_build_adapter.dart';
import 'package:lelexue_chinese/domain/char_build_data.dart';
import 'package:lelexue_chinese/domain/char_build_session.dart';
import 'package:lelexue_chinese/domain/workshop.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';

import 'volume_paths.dart';

List<CharBuildItem> _items(int u) => parseCharBuildItems(
  jsonDecode(File('$testVolumeDir/chinese-unit$u-charbuild-items.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  for (final u in [1, 2]) {
    group('第 $u 单元数据，同一套规则', () {
      late List<CharBuildItem> items;
      late List<GameAnswer> answers;
      late CharBuildSession s;
      setUp(() {
        items = _items(u).take(3).toList();
        answers = [];
        s = CharBuildSession(items, answers.add);
      });

      test('位置全对 → correct 并上报', () {
        final it = s.current!;
        expect(s.submit(it.id, it.solution), CharBuildOutcome.correct);
        expect(answers.single.correct, isTrue);
        expect(answers.single.itemId, it.id);
        expect(s.step, 1);
        expect(s.built.single.id, it.id);
      });

      test('位置错 → wrong，wrongCount 加一，不前进', () {
        final it = s.current!;
        final swapped = {
          for (final e in it.solution.entries)
            e.key: it.solution.entries.firstWhere((x) => x.key != e.key).value,
        };
        expect(s.submit(it.id, swapped), CharBuildOutcome.wrong);
        expect(s.wrongCount, 1);
        expect(s.current, same(it));
        expect(answers.single.correct, isFalse);
      });

      test('错两次高亮；空摆放也算错', () {
        final it = s.current!;
        s.submit(it.id, {});
        expect(s.highlightAnswer, isFalse);
        s.submit(it.id, {});
        expect(s.highlightAnswer, isTrue);
      });

      test('拼错过的字队尾再来一次，只一次', () {
        final first = s.current!;
        s.submit(first.id, {});
        s.submit(first.id, first.solution);
        expect(s.total, 4);
        while (!s.isDone) {
          s.submit(s.current!.id, s.current!.solution);
        }
        expect(s.built.length, 3);
        expect(answers.where((a) => a.itemId == first.id && a.correct).length, 2);
      });

      test('适配器：配置合法且 solution 对应槽位', () {
        final it = items.first;
        final cfg = buildCharBuildConfig(it, s.candidatesFor(it, items));
        final e = DragBuildEngine()..start(cfg);
        for (final sl in it.solution.entries) {
          final part = cfg.parts.firstWhere((p) => p.label == sl.value);
          expect(e.place(sl.key, part.id), isTrue);
        }
        expect(e.submit().completed, isTrue);
        e.dispose();
      });
    });
  }

  test('三档候选：标准不混别字部件，提高档混入', () {
    final items = _items(1);
    final it = items.first;
    final std = CharBuildSession(items, (_) {});
    final adv = CharBuildSession(items, (_) {}, tier: WorkshopTier.advanced);
    expect(std.candidatesFor(it, items).length, 2 + it.distractors.length);
    expect(adv.candidatesFor(it, items).length, greaterThan(std.candidatesFor(it, items).length));
    expect(CharBuildSession(items, (_) {}, tier: WorkshopTier.basic).showSlotHints, isTrue);
    expect(std.showSlotHints, isFalse);
  });
}
