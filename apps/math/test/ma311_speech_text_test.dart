import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';

void main() {
  test('小检查朗读只念题干，不含选项', () async {
    var n = 0;
    final files = Directory('assets/pep/g3a/learn')
        .listSync()
        .whereType<File>()
        .where((f) => RegExp(r'unit\d+\.json$').hasMatch(f.path));
    for (final f in files) {
      for (final l in parseLearnUnit(f.readAsStringSync()).values) {
        for (final s in l.screens) {
          final t = mathLearnSpeechText(s);
          expect(t.contains('选项'), isFalse, reason: '${l.lessonId} 朗读文字含「选项」');
          expect(
            t.contains('？。') || t.contains('！。'),
            isFalse,
            reason: '${l.lessonId} 多余句号',
          );
          final c = s.check;
          if (s.type == 'check' && c != null) {
            n++;
            expect(t.contains(c.stem), isTrue);
            for (final o in c.options) {
              if (!c.stem.contains(o)) {
                expect(t.contains(o), isFalse, reason: '朗读不应含选项 $o');
              }
            }
          }
        }
      }
    }
    expect(n, 40);
  });
}
