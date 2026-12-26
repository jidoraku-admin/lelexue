import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// EN-T-459 / resolution-english T7b：U1 听音放位置不得用课本没有的
// "Point to your eye."，课本 p5 只有 "Look into my eyes."。
void main() {
  test('listen_place 不含课本没有的 Point to your eye.', () {
    final s = File('assets/data/pep/listen_place.json').readAsStringSync();
    expect(s.contains('Point to your eye'), isFalse);
    expect(s.contains('Look into my eyes.'), isTrue);
  });
}
