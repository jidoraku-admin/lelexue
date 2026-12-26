import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/level_run.dart';
import 'package:lelexue_english/domain/ruin_puzzle_adapter.dart';
import 'package:lelexue_english/domain/ruin_puzzle_round.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

/// EN-T-496：认词关答错必须判错、拼修复所有合理顺序都判对（每段只放一段对话）。
List<List<int>> _perms(int n) {
  final out = <List<int>>[];
  void go(List<int> cur, Set<int> used) {
    if (cur.length == n) {
      out.add([...cur]);
      return;
    }
    for (var i = 0; i < n; i++) {
      if (used.add(i)) {
        cur.add(i);
        go(cur, used);
        cur.removeLast();
        used.remove(i);
      }
    }
  }

  go([], {});
  return out;
}

void main() {
  test('认词关：每题恰一个正确项，其余选项全部判错且释义不重叠', () {
    for (var u = 1; u <= 6; u++) {
      final unit = const UnitLoader().parse(
        File('assets/data/pep/unit$u.json').readAsStringSync(),
      );
      for (final level in unit.levels.where((l) => l.stage == Stage.word)) {
        for (final q in level.questions) {
          expect(q.options.toSet().length, q.options.length, reason: q.id);
          for (var i = 0; i < q.options.length; i++) {
            final run = LevelRun(level);
            while (run.current.id != q.id) {
              run.answer(run.current.answer);
              run.next();
            }
            final ok = run.answer(i);
            expect(ok, i == q.answer, reason: '${q.id} 选项 $i');
            if (i != q.answer) {
              expect(run.lastCorrect, isFalse, reason: q.id);
              expect(run.feedback, isNotEmpty, reason: '${q.id} 答错须有提示');
            }
          }
        }
      }
    }
  });

  test('拼修复：每段至多一个问句；所有排列中只有期望顺序与可互换组判对', () {
    final json =
        jsonDecode(File('assets/data/pep/ruin_puzzle.json').readAsStringSync())
            as Map<String, dynamic>;
    var checked = 0;
    for (var u = 1; u <= 6; u++) {
      for (final p in ruinPassagesFromJson(json, 'unit$u')) {
        expect(
          p.chunks.where((c) => c.endsWith('?')).length,
          lessThanOrEqualTo(1),
          reason: '${p.id}：一段只放一段对话，避免另一种合理顺序被判错',
        );
        final n = p.chunks.length;
        bool allowed(List<int> o) {
          // 期望顺序按组内任意排列都算对。
          for (var i = 0; i < n; i++) {
            final g = p.groups.where((g) => g.contains(i)).toList();
            if (g.isEmpty) {
              if (o[i] != i) return false;
            } else if (!g.first.contains(o[i])) {
              return false;
            }
          }
          return true;
        }

        for (final o in _perms(n)) {
          final r = RuinPuzzleRound(passages: [p]);
          final ids = [for (final i in o) 'c$i'];
          // 直接按排列摆好后提交。
          for (var pos = 0; pos < n; pos++) {
            final at = r.engine.order.indexOf(ids[pos]);
            if (at != pos) r.engine.move(at, pos);
          }
          final res = r.engine.submit();
          expect(res.completed, allowed(o), reason: '${p.id} $o');
          checked++;
        }
      }
    }
    expect(checked, greaterThan(100));
  });
}
