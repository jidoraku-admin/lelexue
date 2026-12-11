import 'package:flutter_test/flutter_test.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';

List<SortItem> items(List<String> ids) =>
    [for (final i in ids) SortItem(id: i, label: i, hint: 'h$i')];

void main() {
  late List<GameAnswer> answers;
  late List<SortResult> results;
  late int clock;
  setUp(() {
    answers = [];
    results = [];
    clock = 1000;
  });

  SortConfig cfg({
    List<String> ids = const ['a', 'b', 'c', 'd'],
    SortMode mode = SortMode.linear,
    List<List<String>> groups = const [],
    List<String> critical = const [],
    bool lock = false,
    bool hints = true,
    int seed = 7,
  }) =>
      SortConfig(
        onAnswer: answers.add,
        onResult: results.add,
        id: 'q1',
        items: items(ids),
        expectedOrder: ids,
        mode: mode,
        groups: groups,
        critical: critical,
        lockCorrect: lock,
        allowHints: hints,
        shuffleSeed: seed,
      );

  SortEngine start(SortConfig c) {
    final e = SortEngine(nowMs: () => clock);
    e.start(c);
    return e;
  }

  /// 通过点选换位把当前顺序排成 [target]。
  void arrange(SortEngine e, List<String> target) {
    for (var i = 0; i < target.length; i++) {
      final j = e.order.indexOf(target[i]);
      if (j != i) e.swap(i, j);
    }
  }

  test('线性判定：全对完成并上报', () {
    final e = start(cfg());
    arrange(e, ['a', 'b', 'c', 'd']);
    clock += 800;
    final r = e.submit();
    expect(r.completed, isTrue);
    expect(answers.single.itemId, 'q1');
    expect(answers.single.correct, isTrue);
    expect(answers.single.durationMs, 800);
    expect(results.single.attempt, 1);
    expect(e.completed, isTrue);
  });

  test('线性判定：逐项在位，不在位只标记', () {
    final e = start(cfg());
    arrange(e, ['b', 'a', 'c', 'd']);
    final r = e.submit();
    expect(r.completed, isFalse);
    expect(r.inPlace, {'a': false, 'b': false, 'c': true, 'd': true});
    expect(answers.single.correct, isFalse);
  });

  test('循环判定：任意旋转全对，反向不对', () {
    final e = start(cfg(ids: ['s', 'l', 'g'], mode: SortMode.cyclic));
    arrange(e, ['l', 'g', 's']);
    expect(e.submit().completed, isTrue);

    final f = start(cfg(ids: ['s', 'l', 'g'], mode: SortMode.cyclic));
    arrange(f, ['g', 'l', 's']);
    expect(f.submit().completed, isFalse);
  });

  test('循环判定：逐项以对齐最高的旋转为准', () {
    final e = start(cfg(ids: ['a', 'b', 'c', 'd', 'e'], mode: SortMode.cyclic));
    arrange(e, ['b', 'c', 'd', 'a', 'e']);
    final r = e.submit();
    // 旋转 1 对齐 b c d 三项。
    expect(r.inPlace['b'], isTrue);
    expect(r.inPlace['c'], isTrue);
    expect(r.inPlace['d'], isTrue);
    expect(r.completed, isFalse);
  });

  test('groups：组内互换不计错，越出组段才错', () {
    final c = cfg(ids: ['a', 'b', 'c', 'd'], groups: [
      ['b', 'c']
    ]);
    final e = start(c);
    arrange(e, ['a', 'c', 'b', 'd']);
    expect(e.submit().completed, isTrue);

    final f = start(c);
    arrange(f, ['b', 'a', 'c', 'd']);
    final r = f.submit();
    expect(r.completed, isFalse);
    expect(r.inPlace['b'], isFalse);
  });

  test('初始乱序不等于答案（含 groups、cyclic 等价顺序）', () {
    for (var seed = 0; seed < 50; seed++) {
      final lin = start(cfg(seed: seed));
      expect(lin.order, isNot(['a', 'b', 'c', 'd']));
      final grp = start(cfg(seed: seed, groups: [
        ['b', 'c']
      ]));
      expect(grp.order, isNot(['a', 'b', 'c', 'd']));
      expect(grp.order, isNot(['a', 'c', 'b', 'd']));
      final cyc = start(cfg(ids: ['a', 'b', 'c'], mode: SortMode.cyclic, seed: seed));
      expect(cyc.submit().completed, isFalse);
    }
  });

  test('相同种子初始顺序可复现', () {
    expect(start(cfg(seed: 3)).order, start(cfg(seed: 3)).order);
  });

  test('非法配置抛 ArgumentError', () {
    expect(() => start(cfg(ids: ['a', 'b'])), throwsArgumentError);
    expect(
        () => start(cfg(ids: ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i'])),
        throwsArgumentError);
    expect(() => start(cfg(ids: ['a', 'b', 'b'])), throwsArgumentError);
    expect(() => start(cfg(critical: ['zz'])), throwsArgumentError);
    expect(
        () => start(cfg(groups: [
              ['a', 'c']
            ])),
        throwsArgumentError);
    final bad = SortConfig(
      onAnswer: answers.add,
      id: 'q',
      items: items(['a', 'b', 'c']),
      expectedOrder: ['a', 'b', 'x'],
      shuffleSeed: 1,
    );
    expect(() => start(bad), throwsArgumentError);
    // 全部可互换则不存在非正确的初始顺序。
    expect(
        () => start(cfg(ids: ['a', 'b', 'c'], groups: [
              ['a', 'b', 'c']
            ])),
        throwsArgumentError);
  });

  test('critical：错位时上报，在位时为空', () {
    final e = start(cfg(critical: ['c', 'd']));
    arrange(e, ['a', 'b', 'd', 'c']);
    expect(e.submit().misplacedCritical, ['c', 'd']);
    arrange(e, ['a', 'b', 'c', 'd']);
    expect(e.submit().misplacedCritical, isEmpty);
  });

  test('lockCorrect：在位项锁定，其余继续排', () {
    final e = start(cfg(lock: true));
    arrange(e, ['a', 'c', 'b', 'd']);
    e.submit();
    expect(e.isLocked('a'), isTrue);
    expect(e.isLocked('d'), isTrue);
    expect(e.isLocked('b'), isFalse);
    expect(e.swap(0, 1), isFalse);
    expect(e.move(3, 1), isFalse);
    expect(e.move(1, 2), isTrue);
    expect(e.order, ['a', 'b', 'c', 'd']);
    expect(e.submit().completed, isTrue);
  });

  test('拖动与点选产生相同结果', () {
    final a = start(cfg());
    final b = start(cfg());
    arrange(a, ['a', 'b', 'c', 'd']);
    // 用拖动逐位归位。
    for (var i = 0; i < 4; i++) {
      final j = b.order.indexOf(['a', 'b', 'c', 'd'][i]);
      b.move(j, i);
    }
    expect(b.order, a.order);
    expect(b.submit().completed, a.submit().completed);
  });

  test('拖动：条目顺延', () {
    final e = start(cfg());
    arrange(e, ['a', 'b', 'c', 'd']);
    expect(e.move(0, 2), isTrue);
    expect(e.order, ['b', 'c', 'a', 'd']);
    expect(e.move(9, 0), isFalse);
  });

  test('重置回到初始乱序且不计错误', () {
    final e = start(cfg());
    final init = e.order;
    arrange(e, ['d', 'c', 'b', 'a']);
    e.reset();
    expect(e.order, init);
    expect(e.attempt, 0);
    expect(answers, isEmpty);
  });

  test('提示：连续 3 次未全对后才可见，可关闭，仍不给答案', () {
    final e = start(cfg());
    arrange(e, ['b', 'a', 'c', 'd']);
    e.submit();
    e.submit();
    expect(e.hintsAvailable, isFalse);
    expect(e.hintFor('a'), isNull);
    e.submit();
    expect(e.hintsAvailable, isTrue);
    expect(e.hintFor('a'), 'ha');

    final off = start(cfg(hints: false));
    arrange(off, ['b', 'a', 'c', 'd']);
    for (var i = 0; i < 3; i++) {
      off.submit();
    }
    expect(off.hintsAvailable, isFalse);
  });

  test('完成后不可再提交，未 start 报错', () {
    final e = start(cfg());
    arrange(e, ['a', 'b', 'c', 'd']);
    e.submit();
    expect(e.submit, throwsStateError);
    expect(SortEngine().submit, throwsStateError);
  });

  test('配置类型：kind 为 sort', () {
    expect(cfg().kind, GameMechanicKind.sort);
    expect(() => SortEngine().start(MatchConfig(onAnswer: answers.add, pairs: const [])),
        throwsArgumentError);
  });
}
