// 逐题人工挂点表：主点、次点必须是 idmap 里的教材点号；每题有主点。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('题→点挂接里的点号都在 idmap 里，每题有主点', () {
    final refs = {
      for (final e
          in (jsonDecode(
                File('../../docs/data/physics-g8a-kp-idmap.json')
                    .readAsStringSync(),
              )['map']
              as List))
        (e as Map)['mapId'] as String,
    };
    final qs =
        (jsonDecode(
              File('../../docs/data/physics-g8a-kp-question-map.json')
                  .readAsStringSync(),
            )['questions']
            as Map<String, dynamic>);
    expect(qs.length, greaterThan(600));
    for (final e in qs.entries) {
      final v = e.value as Map<String, dynamic>;
      expect(refs, contains(v['main']), reason: e.key);
      if (v['second'] != null) {
        expect(refs, contains(v['second']), reason: e.key);
      }
    }
  });
}
