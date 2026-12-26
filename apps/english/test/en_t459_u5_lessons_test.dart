import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('EN-T-459 U5 课内词按课本页分课：A 课 p52–53、B 课 p55–56', () {
    final d = jsonDecode(File('assets/data/pep/unit5.json').readAsStringSync())
        as Map<String, dynamic>;
    final m = <String, Set<String>>{
      for (final l in d['lessons'] as List)
        (l as Map)['lessonId'] as String: (l['words'] as List).cast<String>().toSet(),
    };
    expect(
      m['u5-a'],
      <String>{
        'colour', 'orange', 'green', 'red', 'blue', 'make', 'purple', //
        'brown', 'bear', 'yellow', 'duck', 'sea',
      },
    );
    expect(m['u5-b'], <String>{'some', 'pink', 'draw', 'white', 'black'});
  });
}
