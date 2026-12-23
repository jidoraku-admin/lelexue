import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/option_shuffle.dart';

void main() {
  test('洗牌可复现，且答案文字不变', () {
    final a = shuffleOptions('q1', ['甲', '乙', '丙', '丁'], 0);
    final b = shuffleOptions('q1', ['甲', '乙', '丙', '丁'], 0);
    expect(a.options, b.options);
    expect(a.options[a.answerIndex], '甲');
  });

  test('题库：洗牌后正确项位置占比不超 50%', () {
    final correctAt = <int>[];
    for (final f in Directory('assets').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.json')) continue;
      final j = jsonDecode(f.readAsStringSync());
      if (j is! Map || j['questions'] is! List) continue;
      for (final q in (j['questions'] as List)) {
        if (q is! Map || q['options'] is! List || q['answerIndex'] is! int) {
          continue;
        }
        final opts = (q['options'] as List).cast<String>();
        final ai = q['answerIndex'] as int;
        final sh = shuffleOptions('${q['id']}', opts, ai);
        expect(sh.options[sh.answerIndex], opts[ai]);
        correctAt.add(sh.answerIndex);
      }
    }
    expect(correctAt.length, greaterThan(100));
    for (var p = 0; p < 4; p++) {
      final n = correctAt.where((i) => i == p).length;
      expect(n / correctAt.length, lessThanOrEqualTo(0.5), reason: '位置 $p');
    }
  });

  test('学页小检查：洗牌后正确项位置占比不超 55%', () {
    final pos = <int>[];
    for (final f in Directory('assets').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.json')) continue;
      final j = jsonDecode(f.readAsStringSync());
      if (j is! Map || j['lessons'] is! List) continue;
      final slots = SlotBalancer((j['unit'] as int?) ?? 0);
      for (final l in (j['lessons'] as List)) {
        if (l is! Map || l['screens'] is! List) continue;
        final screens = l['screens'] as List;
        for (var k = 0; k < screens.length; k++) {
          final c = (screens[k] as Map)['check'];
          if (c is! Map || c['options'] is! List || c['answer'] is! int) {
            continue;
          }
          final opts = (c['options'] as List).cast<String>();
          final sh = placeOptions(
            '${l['lessonId']}#$k',
            opts,
            c['answer'],
            slots.next(opts.length),
          );
          pos.add(sh.answerIndex);
        }
      }
    }
    expect(pos.length, greaterThan(20));
    // 学页小检查多为 2 选项，样本仅 30 条且按单元均衡，奇数条必有一位多 1 条，故放宽到 55%。
    for (var p = 0; p < 4; p++) {
      final n = pos.where((i) => i == p).length;
      expect(n / pos.length, lessThanOrEqualTo(0.55), reason: '位置 $p');
    }
  });

  /// 收集 [key] 数组下各题洗牌后的正确项位置（nested 时取每个题组的 questions）。
  List<int> collect(
    String key, {
    required String answerKey,
    bool nested = false,
  }) {
    final pos = <int>[];
    void add(Object? q) {
      if (q is! Map || q['options'] is! List || q[answerKey] is! int) return;
      final opts = (q['options'] as List).cast<String>();
      final ai = q[answerKey] as int;
      final sh = shuffleOptions('${q['id']}', opts, ai);
      expect(sh.options[sh.answerIndex], opts[ai]);
      pos.add(sh.answerIndex);
    }

    for (final f in Directory('assets').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.json')) continue;
      final j = jsonDecode(f.readAsStringSync());
      if (j is! Map || j[key] is! List) continue;
      for (final e in (j[key] as List)) {
        if (nested) {
          if (e is Map && e['questions'] is List) {
            (e['questions'] as List).forEach(add);
          }
        } else {
          add(e);
        }
      }
    }
    return pos;
  }

  void expectBalanced(List<int> pos, double limit) {
    for (var p = 0; p < 4; p++) {
      final n = pos.where((i) => i == p).length;
      expect(n / pos.length, lessThanOrEqualTo(limit), reason: '位置 $p');
    }
  }

  test('单元题组（sets）：洗牌后正确项位置占比不超 50%（C-IN-68）', () {
    final pos = collect('sets', answerKey: 'answerIndex', nested: true);
    expect(pos.length, greaterThan(100));
    expectBalanced(pos, 0.5);
  });

  test('实验预测（predictions）：洗牌后正确项位置占比不超 50%（C-IN-68）', () {
    final pos = collect('predictions', answerKey: 'answer');
    expect(pos.length, greaterThan(20));
    expectBalanced(pos, 0.5);
  });
}
