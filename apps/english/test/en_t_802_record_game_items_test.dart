import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/item_result.dart';
import 'package:lelexue_english/domain/kp_codes.dart';
import 'package:lelexue_english/domain/progress.dart';

KpCodes _codes() => KpCodes.fromJson(
  jsonDecode(File('assets/data/pep/kp-idmap.json').readAsStringSync())
      as Map<String, dynamic>,
  jsonDecode(File('assets/data/pep/kp-terms.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  final now = DateTime(2026, 12, 30, 10);
  final body = ['ear', 'eye', 'mouth', 'hand', 'arm'];

  test('玩法里每个词的首答按知识点记下，只记第一次', () {
    final p = Progress();
    final first = [for (final w in body) ItemResult(w, firstTry: w != 'arm')];
    expect(
      p.recordGameItems(
        first,
        _codes(),
        unitNo: 'u01',
        levelId: 'L1',
        now: now,
      ),
      5,
    );
    expect(p.attemptsV1.map((a) => a.knowledgePointId).toSet().length, 1);
    expect(p.attemptsV1.where((a) => !a.correct).length, 1);
    // 同一关重玩：不改首答。
    expect(
      p.recordGameItems(
        [for (final w in body) ItemResult(w, firstTry: true)],
        _codes(),
        unitNo: 'u01',
        levelId: 'L1',
        now: now,
      ),
      0,
    );
    expect(p.attemptsV1.where((a) => !a.correct).length, 1);
  });

  test('一个点的应用题首答 ≥5 道且 ≥80% 时达到 2★，并登记间隔复习', () {
    final p = Progress();
    p.recordGameItems(
      [for (final w in body) ItemResult(w, firstTry: true)],
      _codes(),
      unitNo: 'u01',
      levelId: 'L1',
      now: now,
    );
    expect(p.masteredV1.any((k) => k.endsWith('#2')), isTrue);
    expect(p.reviewsV1, hasLength(1));
  });

  test('没有对应知识点的词句不记', () {
    final p = Progress();
    expect(
      p.recordGameItems(
        [const ItemResult('zzzzqq', firstTry: true)],
        _codes(),
        unitNo: 'u01',
        levelId: 'L1',
        now: now,
      ),
      0,
    );
    expect(p.attemptsV1, isEmpty);
  });
}
