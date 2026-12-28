import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/textbook_activity.dart';

// EN-T-710：U6 单双数——选项洗牌，答案位置不固定；补数列三道都是缺口在中间的 4 选项题。
void main() {
  final data = jsonDecode(
    File('assets/data/pep/unit6.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final acts = jsonDecode(
    File('assets/data/pep/textbook_activities.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  List<ActivityQuestion> round(int seed) =>
      activityQuestionsFromJson(acts, 'unit6', 'odd_even', seed: seed);

  test('补数列三道：缺口在中间、4 个选项', () {
    for (var seed = 1; seed < 40; seed++) {
      final seqs = round(seed).where((q) => q.kind == 'seq').toList();
      expect(seqs.length, 3, reason: 'seed $seed');
      for (final q in seqs) {
        final s = q.raw['seq'] as List;
        final g = s.indexOf(null);
        expect(g > 0 && g < s.length - 1, isTrue, reason: q.id);
        expect(q.options.length, 4, reason: q.id);
      }
    }
  });

  test('答案在选项里的位置分散：每个位置都出现，且没有哪个位置超过一半', () {
    final pos4 = List.filled(4, 0), pos3 = List.filled(3, 0);
    var n4 = 0, n3 = 0;
    for (var seed = 1; seed < 120; seed++) {
      for (final q in round(seed)) {
        if (q.kind == 'sort') continue;
        final i = q.options.indexWhere((o) => o.id == q.answer);
        if (q.options.length == 4) {
          pos4[i]++;
          n4++;
        } else if (q.options.length == 3) {
          pos3[i]++;
          n3++;
        }
      }
    }
    for (final c in pos4) {
      expect(c, greaterThan(0));
      expect(c / n4, lessThan(0.5));
    }
    for (final c in pos3) {
      expect(c, greaterThan(0));
      expect(c / n3, lessThan(0.5));
    }
    expect(data, isNotNull);
  });
}
