import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/ruin_puzzle_adapter.dart';
import 'package:lelexue_english/domain/ruin_puzzle_round.dart';

List<RuinPassage> _passages(int n) => [
  for (var i = 0; i < n; i++)
    RuinPassage(
      id: 'p$i',
      title: '段$i',
      chunks: ['a$i', 'b$i', 'c$i', 'd$i'],
    ),
];

/// 把引擎当前顺序整理成正确顺序（用 swap）。
void _solve(RuinPuzzleRound r) {
  final e = r.engine;
  for (var i = 0; i < r.current.chunks.length; i++) {
    final at = e.order.indexOf('c$i');
    if (at != i) e.swap(at, i);
  }
}

/// 故意拼错：把前两块互换（初始乱序已不正确，这里再确保不是正确序）。
void _break(RuinPuzzleRound r) {
  final e = r.engine;
  _solve(r);
  e.swap(0, 1);
}

void main() {
  test('拼对：判定通过并记入已学', () {
    final r = RuinPuzzleRound(passages: _passages(2), seed: 1);
    _solve(r);
    expect(r.submit(), isTrue);
    expect(r.itemDone, isTrue);
    expect(r.learned.single.id, 'p0');
  });

  test('拼错可重来不扣分：之后仍可拼对，错误只计数', () {
    final r = RuinPuzzleRound(passages: _passages(1), seed: 2);
    _break(r);
    expect(r.submit(), isFalse);
    expect(r.itemDone, isFalse);
    expect(r.learned, isEmpty);
    r.engine.reset();
    _solve(r);
    expect(r.submit(), isTrue);
  });

  test('同一段连续拼错 2 次降档：第一块摆到最上面，后面的段也先摆好', () {
    final r = RuinPuzzleRound(passages: _passages(3), seed: 3);
    _break(r);
    expect(r.submit(), isFalse);
    expect(r.simplified, isFalse);
    r.engine.reset();
    _break(r);
    expect(r.submit(), isFalse);
    expect(r.simplified, isTrue);
    expect(r.justSimplified, isTrue);
    expect(r.engine.order.first, 'c0');
    r.engine.reset();
    _solve(r);
    expect(r.submit(), isTrue);
    r.next();
    expect(r.index, 1);
    expect(r.engine.order.first, 'c0');
  });

  test('一组结束：产出每段已学内容，最后一段 next 无变化', () {
    final r = RuinPuzzleRound(passages: _passages(2), seed: 4);
    expect(r.isFinished, isFalse);
    _solve(r);
    r.submit();
    r.next();
    _solve(r);
    r.submit();
    expect(r.isFinished, isTrue);
    expect(r.learned.map((p) => p.id), ['p0', 'p1']);
    r.next();
    expect(r.index, 1);
  });

  test('碎片数不在 3–8 的段落被拒绝', () {
    expect(
      () => RuinPuzzleRound(
        passages: [const RuinPassage(id: 'x', title: 't', chunks: ['a', 'b'])],
      ),
      throwsArgumentError,
    );
    expect(() => RuinPuzzleRound(passages: const []), throwsArgumentError);
  });

  test('适配器：跳过坏段落与重复 id，缺单元返回空', () {
    final json = {
      'units': {
        'u': {
          'passages': [
            {
              'id': 'ok',
              'title': 't',
              'chunks': ['a', 'b', 'c'],
            },
            {
              'id': 'ok',
              'chunks': ['a', 'b', 'c'],
            },
            {
              'id': 'short',
              'chunks': ['a', 'b'],
            },
            {
              'id': 'blank',
              'chunks': ['a', ' ', 'c'],
            },
          ],
        },
      },
    };
    expect(ruinPassagesFromJson(json, 'u').map((p) => p.id), ['ok']);
    expect(ruinPassagesFromJson(json, 'nope'), isEmpty);
  });

  test('数据驱动：六个单元数据各跑一遍都能拼完', () {
    final json =
        jsonDecode(File('assets/data/pep/ruin_puzzle.json').readAsStringSync())
            as Map<String, dynamic>;
    for (var u = 1; u <= 6; u++) {
      final ps = ruinPassagesFromJson(json, 'unit$u');
      expect(ps.length, greaterThanOrEqualTo(3), reason: 'unit$u');
      for (final p in ps) {
        expect(p.chunks.toSet().length, p.chunks.length, reason: p.id);
      }
      final r = RuinPuzzleRound(passages: ps, seed: u);
      while (true) {
        _solve(r);
        expect(r.submit(), isTrue, reason: 'unit$u');
        if (r.isFinished) break;
        r.next();
      }
      expect(r.learned.length, ps.length);
    }
  });
}
