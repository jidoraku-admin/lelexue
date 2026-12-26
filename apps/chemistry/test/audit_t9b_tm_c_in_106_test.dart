import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-106：T9b 三合一消除能量变化关只留教材例子。
void main() {
  test('tm-u07-k005 无干电池、化学能变电能、煅烧石灰石', () {
    final s = File('assets/rj/g9a/data/chemistry_triple_match.json')
        .readAsStringSync();
    final seg = s.substring(s.indexOf('"id": "tm-u07-k005"'));
    expect(seg, isNot(contains('干电池')));
    expect(seg, isNot(contains('化学能变电能')));
    expect(seg, isNot(contains('煅烧石灰石')));
    expect(seg, contains('生石灰与水反应'));
  });
}
