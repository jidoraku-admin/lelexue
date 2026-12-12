import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/dragbuild/dragbuild_adapter.dart';
import 'package:lelexue_math/dragbuild/dragbuild_judge.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';

Placements pl(List<String> ids) => Map.fromIterable(ids, value: (_) => 'cube0');

/// 枚举全部 2^12 种摆法，找出满足某题的合法摆法。
List<Set<String>> solutions(DragBuildLevel lv) {
  final all = <String>[];
  for (var l = 0; l < dbLayers; l++) {
    for (var r = 0; r < dbRows; r++) {
      for (var c = 0; c < dbCols; c++) {
        all.add(dbSlotId(l, r, c));
      }
    }
  }
  final out = <Set<String>>[];
  for (var m = 1; m < (1 << all.length); m++) {
    final s = <String>{};
    for (var i = 0; i < all.length; i++) {
      if (m & (1 << i) != 0) s.add(all[i]);
    }
    if (lv.judge(pl(s.toList())).correct) out.add(s);
  }
  return out;
}

void main() {
  test('关卡共 10 题，id 唯一，知识点格式合法', () {
    expect(dragBuildLevels.length, 10);
    expect(dragBuildLevels.map((l) => l.id).toSet().length, 10);
    final kp = RegExp(r'^math\.g3\.v1\.u01\.k\d{3}$');
    for (final l in dragBuildLevels) {
      expect(kp.hasMatch(l.knowledgePointId), isTrue, reason: l.id);
    }
  });

  test('每道题都有合法摆法（可解），且空盘不通过', () {
    for (final l in dragBuildLevels) {
      expect(solutions(l), isNotEmpty, reason: l.id);
      expect(l.judge({}).correct, isFalse);
    }
  });

  test('多解：A 类同一正面图有多种摆法都对', () {
    final a1 = dragBuildLevels.firstWhere((l) => l.id == 'db-a1');
    expect(a1.judge(pl(['l0r0c0', 'l0r0c1'])).correct, isTrue);
    expect(a1.judge(pl(['l0r1c0', 'l0r0c1'])).correct, isTrue);
    expect(solutions(a1).length, greaterThan(1));
  });

  test('悬空（下层缺块）判非法', () {
    final a3 = dragBuildLevels.firstWhere((l) => l.id == 'db-a3');
    expect(a3.judge(pl(['l1r0c0', 'l0r0c1'])).correct, isFalse);
    expect(a3.judge(pl(['l0r0c0', 'l1r0c0', 'l0r0c1'])).correct, isTrue);
  });

  test('B 类须正面与上面同时一致', () {
    final b1 = dragBuildLevels.firstWhere((l) => l.id == 'db-b1');
    expect(b1.judge(pl(['l0r0c0', 'l0r0c1'])).correct, isTrue);
    // 正面对、上面不对（多了一块在第二行）
    expect(b1.judge(pl(['l0r0c0', 'l0r0c1', 'l0r1c0'])).correct, isFalse);
    // 上面对、正面不对
    expect(b1.judge(pl(['l0r0c0', 'l0r0c1', 'l0r0c2'])).correct, isFalse);
  });

  test('不提供 perSlot，只给整体对错', () {
    expect(dragBuildLevels.first.judge(pl(['l0r0c0'])).perSlot, isNull);
  });

  test('星级：1 次 3 颗，2–3 次 2 颗，其余 1 颗', () {
    expect([1, 2, 3, 4, 9].map(dragBuildStars).toList(), [3, 2, 2, 1, 1]);
  });

  test('适配层配置合法，引擎走通：搭错后重搭，第 2 次通过', () {
    final answers = <GameAnswer>[];
    final lv = dragBuildLevels.firstWhere((l) => l.id == 'db-a1');
    final e = DragBuildEngine(nowMs: () => 0);
    e.start(buildDragBuildConfig(lv, onAnswer: answers.add));
    e.place('l0r0c0', 'cube0');
    expect(e.submit().completed, isFalse);
    e.place('l0r0c1', 'cube0');
    final r = e.submit();
    expect(r.completed, isTrue);
    expect(r.perSlot, isNull);
    expect(dragBuildStars(r.attempt), 2);
    expect(answers.map((a) => a.correct).toList(), [false, true]);
  });
}
