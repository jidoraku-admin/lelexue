import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// EN-T-459 E10/E11：transform 题收弯引号与 It is/I am 展开写法；guess_sort 提示不再同义反复。
List<dynamic> _items(String f) {
  final d = jsonDecode(File(f).readAsStringSync());
  return d is List ? d : (d as Map).values.whereType<List>().first;
}

void main() {
  test('E10 弯引号与展开写法被收', () {
    const need = {
      'unit1_transform': {
        'english.g3.pep.u01.tr002': ['I’m Wu Binbin', 'I am Wu Binbin'],
        'english.g3.pep.u01.tr005': ['It’s OK', 'It is OK'],
      },
      'unit2_transform': {
        'english.g3.pep.u02.tr004': ['No, it’s my dad', 'No, it is my dad'],
      },
      'unit3_transform': {
        'english.g3.pep.u03.tr001': ['It’s a cat', 'It is a cat'],
        'english.g3.pep.u03.tr002': ['It’s an elephant', 'It is an elephant'],
      },
    };
    need.forEach((file, m) {
      final items = _items('assets/data/pep/question_bank/$file.json');
      m.forEach((id, extra) {
        final q = items.firstWhere((e) => e['id'] == id);
        final acc = (q['answer']['accepted'] as List).cast<String>();
        for (final s in extra) {
          expect(acc, contains(s), reason: '$id 缺 $s');
        }
      });
    });
  });

  test('E11 guess_sort 提示改对', () {
    final s = File('assets/data/pep/guess_sort.json').readAsStringSync();
    expect(s, isNot(contains('arm 手臂是手上的部位')));
    expect(s, isNot(contains('hand 手是手上的部位')));
    expect(s, isNot(contains('ear 耳朵长在脸上')));
    expect(s, contains('ear 耳朵长在头的两侧。'));
    expect(s, contains('arm 是手臂，连着手和肩膀。'));
    expect(s, contains('"头和脸上"'));
  });
}
