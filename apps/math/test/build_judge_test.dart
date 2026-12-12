import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/build_judge.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';

List<BuildItem> load() => parseBuildItems(
    File('assets/data/math-g3-unit01-build-items.json').readAsStringSync());

Placements place(Map<String, int> m) =>
    {for (final e in m.entries) e.key: 'h${e.value}'};

void main() {
  final items = load();

  test('题目数据：B1、B2 各 5 题，知识点格式正确，id 唯一', () {
    expect(items.where((i) => i.kind == 'B1').length, 5);
    expect(items.where((i) => i.kind == 'B2').length, 5);
    expect(items.map((i) => i.id).toSet().length, items.length);
    for (final i in items) {
      expect(isValidKnowledgePointId(i.knowledgePointId), isTrue);
      expect(i.top.length, 3);
    }
  });

  test('每题都存在可行摆法（穷举 4^9），B2 有多解', () {
    for (final item in items) {
      var sols = 0;
      for (var n = 0; n < 262144; n++) {
        final p = <String, String>{};
        var x = n;
        for (var s = 0; s < 9; s++) {
          final h = x % 4;
          x ~/= 4;
          if (h > 0) p[buildSlotId(s ~/ 3, s % 3)] = 'h$h';
        }
        if (judgeBuild(item, p).correct) sols++;
      }
      expect(sols, greaterThan(0), reason: item.id);
      if (item.kind == 'B2') expect(sols, greaterThan(1), reason: item.id);
    }
  });

  test('B1：正确摆法判对；视图不符、多放、空盘判错且只标位置', () {
    final item = items.firstWhere((i) => i.id.endsWith('b1-01'));
    final ok = judgeBuild(item, place({'r1c1': 1, 'r1c2': 2}));
    expect(ok.correct, isTrue);
    expect(ok.perSlot!.values.every((v) => v), isTrue);
    final wrong = judgeBuild(item, place({'r1c1': 1, 'r1c2': 1}));
    expect(wrong.correct, isFalse);
    expect(wrong.perSlot!['r1c2'], isFalse);
    expect(wrong.perSlot!['r1c1'], isTrue);
    final extra = judgeBuild(item, place({'r1c1': 1, 'r1c2': 2, 'r0c0': 1}));
    expect(extra.correct, isFalse);
    expect(extra.perSlot!['r0c0'], isFalse);
    expect(judgeBuild(item, {}).correct, isFalse);
  });

  test('B1：同列前后排叠放取最高作正视图，多种摆法都对', () {
    final item = items.firstWhere((i) => i.id.endsWith('b1-02'));
    expect(judgeBuild(item, place({'r0c0': 3, 'r1c0': 1, 'r2c0': 1})).correct,
        isTrue);
    expect(judgeBuild(item, place({'r0c0': 1, 'r1c0': 3, 'r2c0': 2})).correct,
        isTrue);
    expect(judgeBuild(item, place({'r0c0': 1, 'r1c0': 1, 'r2c0': 2})).correct,
        isFalse);
  });

  test('B2：多种摆法判对；总块数不对只给整体对错', () {
    final item = items.firstWhere((i) => i.id.endsWith('b2-01'));
    expect(judgeBuild(item, place({'r0c0': 1, 'r0c1': 2})).correct, isTrue);
    expect(judgeBuild(item, place({'r0c0': 2, 'r0c1': 1})).correct, isTrue);
    final r = judgeBuild(item, place({'r0c0': 1, 'r0c1': 1}));
    expect(r.correct, isFalse);
    expect(r.perSlot, isNull);
  });

  test('适配层：拖放与点选一致、可撤回，3 次未对后出提示，最终判对', () {
    final answers = <GameAnswer>[];
    final item = items.firstWhere((i) => i.id.endsWith('b2-01'));
    final e = DragBuildEngine();
    e.start(buildConfigFor(item, onAnswer: answers.add));
    expect(e.place('r0c0', 'h1'), isTrue);
    e.selectPart('h2');
    expect(e.tapSlot('r0c1'), isTrue);
    expect(e.placements, {'r0c0': 'h1', 'r0c1': 'h2'});
    expect(e.undo(), isTrue);
    expect(e.placements, {'r0c0': 'h1'});
    for (var i = 0; i < 3; i++) {
      expect(e.submit().completed, isFalse);
    }
    expect(e.hintsAvailable, isTrue);
    e.place('r0c1', 'h2b');
    expect(e.submit().completed, isTrue);
    expect(answers.length, 4);
    expect(answers.last.correct, isTrue);
  });
}
