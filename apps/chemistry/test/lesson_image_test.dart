import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/unit_manifest.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('学习数据里每一课都有配图，且是 SVG', () async {
    var n = 0;
    for (var u = 1; u <= 7; u++) {
      final raw = await rootBundle.loadString(
        'assets/rj/g9a/learn/unit0$u.json',
      );
      for (final l in (jsonDecode(raw)['lessons'] as List)) {
        final short = (l['lessonId'] as String).replaceFirst(
          'chemistry.g9.v1.',
          '',
        );
        final text = await rootBundle.loadString(lessonImageAssetPath(short));
        expect(text, contains('<svg'), reason: short);
        expect(text, isNot(contains('href')), reason: short);
        n++;
      }
    }
    expect(n, 28);
  });

  test('缺专图时回退学科主插画', () async {
    final p = lessonImageAssetPath('u99.l9', available: <String>{});
    expect(p, endsWith(chemistryMainIllustration));
    expect(await rootBundle.loadString(p), contains('<svg'));
  });
}
