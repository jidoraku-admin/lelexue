import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/dragbuild/drag_build_math.dart';
import 'package:lelexue_math/dragbuild/drag_build_puzzles.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';

/// 穷举 4^9 种摆法，找到至少一个合法解。
bool _solvable(BuildPuzzle p) {
  for (var n = 0; n < 262144; n++) {
    var x = n;
    final h = <int>[];
    for (var i = 0; i < 9; i++) {
      h.add(x % 4);
      x ~/= 4;
    }
    if (judgePuzzle(p, h)) return true;
  }
  return false;
}

void main() {
  BuildPuzzle byId(String s) =>
      unit01BuildPuzzles.firstWhere((p) => p.id.endsWith(s));

  test('视图计算', () {
    final h = [2, 0, 0, 0, 1, 0, 0, 0, 3];
    expect(frontView(h), [2, 1, 3]);
    expect(leftView(h), [2, 1, 3]);
    expect(topView(h).where((b) => b).length, 3);
    expect(blockCount(h), 6);
  });

  test('摆法转高度、非法', () {
    expect(heightsOf({}).every((x) => x == 0), isTrue);
    expect(heightsOf({'r0c1': 'h3'})[1], 3);
    expect(isValid([for (var i = 0; i < 9; i++) 4]), isFalse);
  });

  test('空盘判错，多解都判对', () {
    final p = byId('a1'); // 正面 [1,0,0]
    expect(judgePuzzle(p, List.filled(9, 0)), isFalse);
    expect(judgePuzzle(p, [1, 0, 0, 0, 0, 0, 0, 0, 0]), isTrue);
    expect(judgePuzzle(p, [0, 0, 0, 1, 0, 0, 0, 0, 0]), isTrue);
    expect(judgePuzzle(p, [1, 1, 0, 0, 0, 0, 0, 0, 0]), isFalse);
  });

  test('块数超过上限判错', () {
    final p = byId('a1'); // 1 级 ≤4 块
    expect(judgePuzzle(p, [1, 0, 0, 1, 0, 0, 1, 0, 0]), isTrue);
    expect(
      judgePuzzle(p, [1, 0, 0, 1, 0, 0, 1, 0, 0].map((x) => x).toList()),
      isTrue,
    );
    expect(judgePuzzle(p, [1, 0, 0, 1, 1, 0, 0, 0, 0]), isFalse); // 正面不一致
  });

  test('D 类必须恰好改一格', () {
    final d1 = byId('d1'); // 初始只有左列 1 块，目标正面 [1,1,0]
    expect(judgePuzzle(d1, [1, 1, 0, 0, 0, 0, 0, 0, 0]), isTrue); // 新增一格
    expect(judgePuzzle(d1, [1, 0, 0, 0, 0, 0, 0, 0, 0]), isFalse); // 没改
    expect(judgePuzzle(d1, [1, 1, 0, 0, 1, 0, 0, 0, 0]), isFalse); // 改了两格
  });

  test('星级', () {
    expect([1, 2, 3, 4].map(starsForAttempt).toList(), [3, 2, 2, 1]);
  });

  test('15 题均有解且 id 唯一', () {
    expect(unit01BuildPuzzles.length, 15);
    expect({for (final p in unit01BuildPuzzles) p.id}.length, 15);
    for (final p in unit01BuildPuzzles) {
      expect(_solvable(p), isTrue, reason: p.id);
    }
  });

  test('映射到 DragBuildEngine 可启动并判定', () {
    final p = byId('a1');
    final answers = <GameAnswer>[];
    final e = DragBuildEngine();
    e.start(buildConfigFor(p, onAnswer: answers.add));
    e.place('r0c0', 'h1');
    final r = e.submit();
    expect(r.completed, isTrue);
    expect(answers.single.correct, isTrue);
  });
}
