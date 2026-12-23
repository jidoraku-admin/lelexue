// CH-121：学习关小检查与阅读选择题的选项洗牌：答案仍可判定、结果可复现、位置不扎堆。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/domain/option_shuffle.dart';
import 'package:lelexue_chinese/domain/reading_session.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';

import 'volume_paths.dart';

void main() {
  test('shuffleOptions：答案文字不变且可复现', () {
    final a = shuffleOptions('q1', ['甲', '乙', '丙'], 0);
    final b = shuffleOptions('q1', ['甲', '乙', '丙'], 0);
    expect(a.options, b.options);
    expect(a.options[a.answerIndex], '甲');
    expect(a.options.toSet(), {'甲', '乙', '丙'});
  });

  test('LearnScreen：答案重映射，位置占比不超 50%', () {
    final counts = <int, int>{};
    for (var i = 0; i < 60; i++) {
      final s = LearnScreen.fromJson({
        'type': 'check',
        'text': '题$i',
        'options': ['对', '错一', '错二'],
        'answerIndex': 0,
      });
      expect(s.options[s.answerIndex!], '对');
      counts[s.answerIndex!] = (counts[s.answerIndex!] ?? 0) + 1;
    }
    for (final c in counts.values) {
      expect(c / 60, lessThanOrEqualTo(0.5));
    }
  });

  test('ReadingData：答案重映射，位置占比不超 50%', () {
    final qs = [
      for (var i = 0; i < 60; i++)
        {
          'id': 'r$i',
          'question': '问$i',
          'options': ['对', '错一', '错二'],
          'answerIndex': 0,
        },
    ];
    final d = ReadingData.fromJson({'passage': '一段话。', 'questions': qs});
    final counts = <int, int>{};
    for (final q in d.questions) {
      expect(q.options[q.answerIndex], '对');
      counts[q.answerIndex] = (counts[q.answerIndex] ?? 0) + 1;
    }
    for (final c in counts.values) {
      expect(c / 60, lessThanOrEqualTo(0.5));
    }
  });

  test('CH-123：真实 unit1～8 阅读题，答案位置占比不超 50%，各单元排布不全相同', () {
    final counts = <int, int>{};
    final layouts = <String>{};
    var total = 0;
    for (var n = 1; n <= 8; n++) {
      final data = ChineseUnitData.fromJson(
        jsonDecode(
          File('$testVolumeDir/chinese-unit$n.json').readAsStringSync(),
        ) as Map<String, dynamic>,
      );
      layouts.add(data.reading.questions.map((q) => q.answerIndex).join(','));
      for (final q in data.reading.questions) {
        counts[q.answerIndex] = (counts[q.answerIndex] ?? 0) + 1;
        total++;
      }
    }
    expect(total, 39);
    for (final c in counts.values) {
      expect(c / total, lessThanOrEqualTo(0.5));
    }
    expect(layouts.length, greaterThan(1));
  });
}
