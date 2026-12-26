import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// EN-T-459 resolution-english B1 S1：U1 的跟读与点词成句不放 U2 p17 chant 的句子，
// 各 6 条，补教材 p4 的两句。
void main() {
  List items(String f) =>
      (jsonDecode(File('assets/data/pep/$f.json').readAsStringSync())['units']
          ['unit1']['items'] as List);

  for (final f in ['sentence_tap', 'read_along_score']) {
    test('$f U1 共 6 条，无 How are you / How do you do，含 p4 两句', () {
      final en = items(f).map((e) => e['en'] as String).toList();
      expect(en.length, 6);
      expect(en.any((e) => e.startsWith('How ')), isFalse);
      expect(en, contains("Hello! I'm Mike Black."));
      expect(en, contains('Hi! My name is Wu Binbin.'));
    });
  }
}
