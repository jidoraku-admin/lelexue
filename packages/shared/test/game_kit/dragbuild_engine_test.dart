import 'package:flutter_test/flutter_test.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';

void main() {
  late List<GameAnswer> answers;
  late List<BuildResult> results;
  late int clock;
  setUp(() {
    answers = [];
    results = [];
    clock = 1000;
  });

  const slots = [
    DragSlot(id: 's1', acceptsKind: {'a'}, x: 0, y: 0, w: 1, h: 1),
    DragSlot(id: 's2', acceptsKind: {'a', 'b'}, x: 1, y: 0, w: 1, h: 1),
    DragSlot(id: 's3', acceptsKind: {'b'}, x: 2, y: 0, w: 1, h: 1),
  ];
  const parts = [
    DragPart(id: 'p1', kind: 'a', hint: 'h1'),
    DragPart(id: 'p2', kind: 'a', hint: 'h2'),
    DragPart(id: 'p3', kind: 'b', hint: 'h3'),
    DragPart(id: 'p4', kind: 'b'),
  ];
  const sol = {'s1': 'p1', 's2': 'p2', 's3': 'p3'};

  DragBuildConfig cfg({
    List<DragSlot> sl = slots,
    List<DragPart> pt = parts,
    Map<String, String>? solution = sol,
    JudgeResult Function(Placements)? judge,
    bool ordered = false,
    CheckMode mode = CheckMode.onSubmit,
    List<String> critical = const [],
    bool lock = false,
    bool hints = true,
    BuildLayout layout = BuildLayout.free,
    int seed = 3,
  }) =>
      DragBuildConfig(
        onAnswer: answers.add,
        onResult: results.add,
        id: 'q1',
        slots: sl,
        parts: pt,
        layout: layout,
        solution: solution,
        judge: judge,
        ordered: ordered,
        checkMode: mode,
        critical: critical,
        lockCorrect: lock,
        allowHints: hints,
        shuffleSeed: seed,
      );

  DragBuildEngine start(DragBuildConfig c) {
    final e = DragBuildEngine(nowMs: () => clock);
    e.start(c);
    return e;
  }

  void fillCorrect(DragBuildEngine e) {
    sol.forEach(e.place);
  }

  test('solution 逐槽比对：全对完成并上报', () {
    final e = start(cfg());
    clock += 700;
    fillCorrect(e);
    final r = e.submit();
    expect(r.completed, isTrue);
    expect(r.attempt, 1);
    expect(r.perSlot, {'s1': true, 's2': true, 's3': true});
    expect(answers.single.itemId, 'q1');
    expect(answers.single.correct, isTrue);
    expect(answers.single.durationMs, 700);
    expect(e.completed, isTrue);
    expect(results.single.completed, isTrue);
  });

  test('空槽与放错均不正确，反馈不含正确部件', () {
    final e = start(cfg());
    e.place('s1', 'p2');
    e.place('s2', 'p1');
    final r = e.submit();
    expect(r.completed, isFalse);
    expect(r.perSlot, {'s1': false, 's2': false, 's3': false});
    expect(answers.single.correct, isFalse);
    expect(e.completed, isFalse);
  });

  test('kind 不兼容弹回，不算错误', () {
    final e = start(cfg());
    expect(e.place('s1', 'p3'), isFalse);
    expect(e.placements, isEmpty);
    expect(answers, isEmpty);
    expect(e.attempt, 0);
  });

  test('不可复用部件移动到新槽位', () {
    final e = start(cfg());
    e.place('s1', 'p1');
    e.place('s2', 'p1');
    expect(e.placements, {'s2': 'p1'});
  });

  test('可复用部件可同时放多个槽位（grid）', () {
    const gs = [
      DragSlot(id: 'g1', acceptsKind: {'k'}, row: 0, col: 0),
      DragSlot(id: 'g2', acceptsKind: {'k'}, row: 0, col: 1),
    ];
    const gp = [
      DragPart(id: 'cube', kind: 'k', reusable: true),
      DragPart(id: 'cube2', kind: 'k', reusable: true),
    ];
    final e = start(cfg(
      sl: gs,
      pt: gp,
      layout: BuildLayout.grid,
      solution: {'g1': 'cube', 'g2': 'cube'},
    ));
    e.place('g1', 'cube');
    e.place('g2', 'cube');
    expect(e.placements, {'g1': 'cube', 'g2': 'cube'});
    expect(e.submit().completed, isTrue);
  });

  test('ordered：放置顺序错则不完成', () {
    final e = start(cfg(ordered: true));
    e.place('s2', 'p2');
    e.place('s1', 'p1');
    e.place('s3', 'p3');
    final r = e.submit();
    expect(r.completed, isFalse);
    expect(r.perSlot!['s3'], isTrue);
    expect(r.perSlot!['s1'], isFalse);

    // 重新按 solution 声明顺序放置后完成。
    e.clear();
    fillCorrect(e);
    expect(e.submit().completed, isTrue);
  });

  test('judge 被采信，且优先于 solution；perSlot 缺省时只给整体', () {
    final e = start(cfg(
      judge: (p) => JudgeResult(correct: p.length == 2),
    ));
    e.place('s1', 'p2');
    expect(e.submit().completed, isFalse);
    e.place('s2', 'p1');
    final r = e.submit();
    expect(r.completed, isTrue);
    expect(r.perSlot, isNull);
  });

  test('只给 judge 不给 solution 合法', () {
    final e = start(cfg(
      solution: null,
      judge: (p) => JudgeResult(correct: true, perSlot: {'s1': true}),
    ));
    e.place('s1', 'p1');
    expect(e.submit().perSlot, {'s1': true});
  });

  test('非法配置抛 ArgumentError', () {
    void bad(DragBuildConfig c) => expect(
          () => DragBuildEngine().start(c),
          throwsArgumentError,
        );
    bad(cfg(solution: null)); // 两者皆缺
    bad(cfg(solution: {'zz': 'p1'})); // 槽位不存在
    bad(cfg(solution: {'s1': 'zz'})); // 部件不存在
    bad(cfg(solution: {'s1': 'p3'})); // kind 不兼容
    bad(cfg(solution: {'s1': 'p1', 's2': 'p1'})); // 不可复用重复
    bad(cfg(pt: [parts[0], parts[0], parts[2]])); // 部件 id 重复
    bad(cfg(sl: [slots[0], slots[0]])); // 槽位 id 重复
    bad(cfg(pt: parts.sublist(0, 2))); // 部件少于槽位
    bad(cfg(critical: ['nope']));
    bad(cfg(layout: BuildLayout.grid)); // 槽位无 row、col
    bad(cfg(sl: const [])); // 无槽位
  });

  test('托盘初始排列不等于正解，且同种子可复现', () {
    for (var seed = 0; seed < 30; seed++) {
      final e = start(cfg(seed: seed));
      expect(e.tray.sublist(0, 3), isNot(['p1', 'p2', 'p3']));
      final e2 = start(cfg(seed: seed));
      expect(e2.tray, e.tray);
      expect(e.tray.toSet(), {'p1', 'p2', 'p3', 'p4'});
    }
  });

  test('lockCorrect：判定后锁定正确槽位', () {
    final e = start(cfg(lock: true));
    e.place('s1', 'p1');
    e.place('s2', 'p3');
    e.submit();
    expect(e.isLocked('s1'), isTrue);
    expect(e.isLocked('s2'), isFalse);
    expect(e.place('s1', 'p2'), isFalse);
    expect(e.remove('s1'), isFalse);
    e.clear();
    expect(e.placements, {'s1': 'p1'});
  });

  test('lockCorrect：锁定后撤回不会清空已锁定的格子（EN-T-515）', () {
    final e = start(cfg(lock: true));
    e.place('s2', 'p3');
    e.place('s1', 'p1');
    e.submit();
    expect(e.isLocked('s1'), isTrue);
    // 锁定后只剩锁定之后的操作可撤回：此时无可撤回，锁定格仍有零件。
    expect(e.canUndo, isFalse);
    expect(e.undo(), isFalse);
    expect(e.placements['s1'], 'p1');
    // 锁定之后再放的零件可以撤回，锁定格不受影响。
    e.place('s2', 'p2');
    expect(e.undo(), isTrue);
    // 撤回回到「锁定后」的状态：锁定格仍在，放错的 s2 仍是 p3。
    expect(e.placements, {'s1': 'p1', 's2': 'p3'});
    expect(e.place('s2', 'p2'), isTrue);
    expect(e.place('s3', 'p3'), isTrue);
    expect(e.submit().completed, isTrue);
  });

  test('critical：放错或留空的关键槽位单独上报', () {
    final e = start(cfg(critical: ['s3', 's1']));
    e.place('s1', 'p1');
    e.place('s3', 'p4');
    final r = e.submit();
    expect(r.wrongCritical, ['s3']);
    expect(results.single.wrongCritical, ['s3']);
  });

  test('撤回与清空不计错误、不上报', () {
    final e = start(cfg());
    expect(e.undo(), isFalse);
    e.place('s1', 'p1');
    e.place('s2', 'p2');
    expect(e.undo(), isTrue);
    expect(e.placements, {'s1': 'p1'});
    e.clear();
    expect(e.placements, isEmpty);
    expect(e.undo(), isTrue);
    expect(e.placements, {'s1': 'p1'});
    expect(e.attempt, 0);
    expect(answers, isEmpty);
  });

  test('点选放置与拖动结果一致；点同一部件取消选择', () {
    final a = start(cfg());
    final b = start(cfg());
    sol.forEach(a.place);
    sol.forEach((s, p) {
      b.selectPart(p);
      expect(b.selectedPart, p);
      expect(b.tapSlot(s), isTrue);
      expect(b.selectedPart, isNull);
    });
    expect(b.placements, a.placements);
    final c = start(cfg());
    c.selectPart('p1');
    c.selectPart('p1');
    expect(c.selectedPart, isNull);
    expect(c.tapSlot('s1'), isFalse);
    c.selectPart('p3');
    expect(c.tapSlot('s1'), isFalse); // 不兼容，弹回
    expect(c.selectedPart, isNull);
  });

  test('提示：连续 3 次未全对后才出现，可关闭，不显示答案', () {
    final e = start(cfg());
    expect(e.hintFor('p1'), isNull);
    e.submit();
    e.submit();
    expect(e.hintsAvailable, isFalse);
    e.submit();
    expect(e.hintsAvailable, isTrue);
    expect(e.hintFor('p1'), 'h1');
    expect(e.hintFor('p4'), isNull);

    final off = start(cfg(hints: false));
    for (var i = 0; i < 4; i++) {
      off.submit();
    }
    expect(off.hintsAvailable, isFalse);
  });

  test('onPlace：每次放置即判定上报', () {
    final e = start(cfg(mode: CheckMode.onPlace));
    e.place('s1', 'p1');
    expect(answers.length, 1);
    expect(answers.last.correct, isFalse);
    e.place('s2', 'p2');
    e.place('s3', 'p3');
    expect(answers.length, 3);
    expect(answers.last.correct, isTrue);
    expect(e.completed, isTrue);
    expect(results.last.attempt, 3);
  });

  test('未 start 访问配置抛 StateError；完成后不能再放置', () {
    expect(() => DragBuildEngine().submit(), throwsStateError);
    final e = start(cfg());
    fillCorrect(e);
    e.submit();
    expect(e.place('s1', 'p2'), isFalse);
    expect(() => e.submit(), throwsStateError);
  });
}
