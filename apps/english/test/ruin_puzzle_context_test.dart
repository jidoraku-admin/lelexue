import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/ruin_puzzle_adapter.dart';

/// EN-T-479：拼修复每段顺序合乎语境——道别「Bye!」一定在最后，问候先于介绍；同一段里没有重复碎片。
void main() {
  test('第 1 单元拼修复：再见段先打招呼、再互相认识、最后道别；各段碎片不重复', () {
    final json = jsonDecode(
      File('assets/data/pep/ruin_puzzle.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    for (var u = 1; u <= 6; u++) {
      for (final p in ruinPassagesFromJson(json, 'unit$u')) {
        expect(
          p.chunks.toSet().length,
          p.chunks.length,
          reason: '${p.id} 碎片重复',
        );
        final bye = p.chunks.indexOf('Bye!');
        if (bye >= 0) {
          expect(bye, p.chunks.length - 1, reason: '${p.id}：Bye! 必须在最后');
        }
      }
    }
    final p2 = ruinPassagesFromJson(
      json,
      'unit1',
    ).firstWhere((p) => p.id == 'u1-p2');
    expect(p2.chunks, [
      'Hi!',
      'Hello!',
      'Nice to meet you.',
      'Nice to meet you too.',
      'Bye!',
    ]);
  });
}
