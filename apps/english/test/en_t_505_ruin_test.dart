import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/ruin_puzzle_adapter.dart';

/// EN-T-505：拼修复数据——小花园只有「问→答→谢谢」一种顺序；U6 买东西里「给你」有对应的 Here you are. 碎片。
void main() {
  final json =
      jsonDecode(File('assets/data/pep/ruin_puzzle.json').readAsStringSync())
          as Map<String, dynamic>;

  test('Unit 4 小花园：问答在前、谢谢在后，译文顺序与英文一致', () {
    final p = ruinPassagesFromJson(json, 'unit4').firstWhere((p) => p.id == 'u4-p3');
    expect(p.chunks, ['How can we help?', 'We can water the flowers.', 'Thank you.']);
    expect(p.zh.indexOf('怎么帮忙') < p.zh.indexOf('浇水'), isTrue);
    expect(p.zh.indexOf('浇水') < p.zh.indexOf('谢谢'), isTrue);
  });

  test('Unit 6 买东西：译文里的「给你」对应 Here you are. 碎片', () {
    final p = ruinPassagesFromJson(json, 'unit6').firstWhere((p) => p.id == 'u6-p2');
    expect(p.zh, contains('给你'));
    expect(p.chunks, contains('Here you are.'));
    expect(p.chunks.last, 'Here you are.');
  });
}
