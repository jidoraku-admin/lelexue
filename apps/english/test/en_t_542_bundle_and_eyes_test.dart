import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/dialogue_play_adapter.dart';

void main() {
  test('EN-T-542 U6 看图数眼睛：步骤带 hintEyes，题面不再把答案写在场景说明里', () {
    final json =
        jsonDecode(File('assets/data/pep/dialogue_play.json').readAsStringSync())
            as Map<String, dynamic>;
    final scenes = dialogueScenesFromJson(
      json,
      'unit6',
      lesson: 2,
      count: 99,
    );
    final eyes = scenes.firstWhere((s) => s.title == '看图数眼睛');
    expect(eyes.steps.single.hintEyes, 2);
    expect(eyes.role, isNot(contains('2 只')));
  });

  test('EN-T-542 英语页面里的 SvgPicture.asset 都带 bundle（hub 里才读得到包内图）', () {
    final bad = <String>[];
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final s = f.readAsStringSync();
      for (final m in RegExp(r'SvgPicture\.asset\(').allMatches(s)) {
        var d = 1;
        var j = m.end;
        while (d > 0) {
          final c = s[j++];
          if (c == '(') d++;
          if (c == ')') d--;
        }
        if (!s.substring(m.end, j).contains('bundle:')) {
          bad.add('${f.path}:${s.substring(0, m.start).split('\n').length}');
        }
      }
    }
    expect(bad, isEmpty);
  });
}
