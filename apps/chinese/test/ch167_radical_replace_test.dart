// CH-167：偏旁牌与偏旁找字换成本单元生字；教材只在 P56（口字旁）、P93（虫字旁、鱼字旁）、
// P107（目字旁）讲到偏旁，这三处保留，其余不再出「偏旁为扌」之类的题。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/radical_pick_adapter.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';

import 'volume_paths.dart';

Map<String, dynamic> _raw(int u) =>
    jsonDecode(File('$testVolumeDir/chinese-unit$u.json').readAsStringSync())
        as Map<String, dynamic>;

List<Map<String, dynamic>> _cards(Map<String, dynamic> raw) {
  final b = raw['stepB_cardplay'] as Map<String, dynamic>;
  return [b['start'], ...(b['hand'] as List)].cast<Map<String, dynamic>>();
}

void main() {
  for (var u = 1; u <= 8; u++) {
    group('第 $u 单元', () {
      final raw = _raw(u);
      final data = ChineseUnitData.fromJson(raw);

      test('每张牌都有读音，且每一课至少有 3 张牌可玩', () {
        final cards = _cards(raw);
        expect(
          cards.every((c) => (c['pinyin'] as String?)?.isNotEmpty == true),
          isTrue,
        );
        final byLesson = <int, int>{};
        for (final c in cards) {
          byLesson[c['lesson'] as int] =
              (byLesson[c['lesson'] as int] ?? 0) + 1;
        }
        for (final l in data.lessonNos) {
          expect(
            byLesson[l] ?? 0,
            greaterThanOrEqualTo(3),
            reason: '第 $l 课牌不足',
          );
        }
      });

      test('每一课的字音字形辨认、找字都够玩一组', () {
        for (final l in data.lessonNos) {
          expect(
            buildRadicalPickQuestions(data, lesson: l),
            isNotEmpty,
            reason: '第 $l 课辨认题为空',
          );
          final d = data.forLesson(l);
          expect(d.fallingTargets, isNotEmpty, reason: '第 $l 课找字无目标');
          expect(d.fallingDistractors, isNotEmpty, reason: '第 $l 课找字无干扰');
        }
      });

      test('找字题干除第 12 课口字旁（P56）外不再说偏旁', () {
        for (final l in data.lessonNos) {
          final q = data.forLesson(l).fallingQuestion;
          if (u == 4 && l == 12) {
            expect(q, contains('口'));
          } else {
            expect(q.contains('偏旁'), isFalse, reason: '第 $l 课：$q');
          }
        }
        if (u != 4) {
          expect(
            (raw['stepC_falling'] as Map)['question'],
            isNot(contains('偏旁')),
          );
        }
      });

      test('仍标偏旁的牌只有教材讲到的口字旁、虫字旁、鱼字旁、目字旁', () {
        for (final c in _cards(raw)) {
          final r = c['radical'] as String;
          expect(
            r == '生字' || const {'口', '虫', '鱼', '目'}.contains(r),
            isTrue,
            reason: '${c['char']} 标了 $r',
          );
        }
      });
    });
  }

  test('第 4 单元补齐口字旁 7 张牌（P56：咬叼嚼咽啃吞含）', () {
    final kou = {
      for (final c in _cards(_raw(4)))
        if (c['radical'] == '口') c['char'] as String,
    };
    expect(kou, {'咬', '叼', '嚼', '咽', '啃', '吞', '含'});
  });

  test('第 7 单元第 22 课有 P93 虫字旁、鱼字旁牌；第 8 单元第 25 课有 P107 目字旁牌', () {
    final c7 = _cards(_raw(7)).where((c) => c['lesson'] == 22).toList();
    expect({
      for (final c in c7)
        if (c['radical'] != '生字') c['char'] as String,
    }, containsAll(['螺', '螃', '蟹', '鲤', '鲫', '鲨', '虾']));
    final c8 = _cards(_raw(8)).where((c) => c['lesson'] == 25).toList();
    expect(
      {
        for (final c in c8)
          if (c['radical'] == '目') c['char'] as String,
      },
      {'睁', '眨', '瞪', '瞅'},
    );
  });
}
