// CH-94：教材没有偏旁讲法的字，偏旁选字改出字音辨认题；教材讲偏旁处（U4 口字旁、U7 虫字旁）保留偏旁题。

import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/unit_loader.dart';
import 'package:lelexue_chinese/domain/radical_pick_adapter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('第 1–8 单元：有拼音的卡出字音题且答案唯一，只有 U4 口字旁、U7 虫字旁保留偏旁题', () async {
    final radicalQs = <String>{};
    for (var u = 1; u <= 8; u++) {
      final data = await loadUnitData(u, rootBundle);
      final qs = buildRadicalPickQuestions(data, random: Random(1));
      expect(qs, isNotEmpty, reason: 'U$u');
      for (final q in qs) {
        if (q.sound) {
          expect(data.cardPinyin[q.answer.id], q.radical, reason: 'U$u');
          final same = q.options.where(
            (o) => data.cardPinyin[o.id] == q.radical,
          );
          expect(same.length, 1, reason: 'U$u ${q.answer.prompt}');
        } else {
          radicalQs.add('U$u${q.answer.prompt}');
        }
      }
    }
    expect(
      radicalQs.every((e) => e.startsWith('U4') || e.startsWith('U7')),
      isTrue,
    );
  });

  test('sound: false 时只出偏旁题', () async {
    final data = await loadUnitData(1, rootBundle);
    final qs = buildRadicalPickQuestions(data, sound: false);
    expect(qs.every((q) => !q.sound), isTrue);
  });
}
