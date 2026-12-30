import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/item_result.dart';
import 'package:lelexue_english/domain/kp_codes.dart';
import 'package:lelexue_english/domain/practice_mastery.dart';
import 'package:lelexue_english/domain/progress.dart';

void main() {
  final codes = KpCodes.fromJson(
    jsonDecode(File('assets/data/pep/kp_codes.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  // 取一个有至少 5 个词句的点，造一局。
  final big = codes.points.firstWhere((p) => p.terms.length >= 5);
  final unit = big.code.split('.')[3]; // 如 u03

  test('kpUnitOf', () {
    expect(kpUnitOf('unit3'), 'u03');
    expect(kpUnitOf('x'), isNull);
  });

  test('一局首答按知识点记入 attempts，题型 use、未用提示', () {
    final p = Progress();
    final items = [
      ItemResult(big.terms[0], firstTry: true),
      ItemResult(big.terms[1], firstTry: false),
    ];
    p.recordPractice(
      'lesson-1',
      items,
      codes,
      DateTime(2026, 12, 30),
      unit: unit,
    );
    expect(p.attempts, isNotEmpty);
    expect(p.attempts.every((a) => a.itemType == 'use'), isTrue);
    expect(p.attempts.every((a) => !a.hintUsed), isTrue);
  });

  test('某点首次达 2★ 登记 1 天后的复习，且不重复登记', () {
    final p = Progress();
    final now = DateTime(2026, 12, 30);
    final items = [
      for (final t in big.terms.take(5)) ItemResult(t, firstTry: true),
    ];
    final s = p.recordPractice('lesson-1', items, codes, now, unit: unit);
    expect(p.mastered, contains('${big.code}#2'));
    expect(p.reviews.map((r) => r.knowledgePointId), contains(big.code));
    expect(p.reviews.first.dueDay, DateTime(2026, 12, 31));
    expect(s.first.learned, isTrue);
    p.recordPractice('lesson-1', items, codes, now, unit: unit);
    expect(p.reviews.where((r) => r.knowledgePointId == big.code).length, 1);
  });

  test('首答不足 80% 的点列入「还要再练」，不登记复习', () {
    final p = Progress();
    final items = [
      for (final t in big.terms.take(5)) ItemResult(t, firstTry: false),
    ];
    final s = p.recordPractice(
      'lesson-1',
      items,
      codes,
      DateTime(2026, 12, 30),
      unit: unit,
    );
    expect(s.every((e) => !e.learned), isTrue);
    expect(p.reviews, isEmpty);
  });
}
