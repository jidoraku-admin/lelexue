import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/story/story_data.dart';

void main() {
  const files = [
    'story-ch01-race',
    'story-ch02-echo',
    'story-ch03-frost',
    'story-ch04-mirror-maze',
    'story-ch05-garden',
    'story-ch06-gem',
    'concept-ch01-k',
  ];
  for (final f in files) {
    test('$f 的镜头标注文案来自数据文件', () {
      final src = File('assets/pep/g8a/data/$f.json').readAsStringSync();
      final segs = parseStorySegments(src);
      final texts = (jsonDecode(src) as Map)['shotTexts'] as Map;
      expect(
        texts.keys,
        containsAll(['artLabel', 'placeholderLabel', 'placeholderTag']),
      );
      final shot = segs.first.shots.first;
      expect(shot.texts, isNotNull);
      for (final l in [
        shot.artLabel,
        shot.placeholderLabel,
        shot.placeholderTag,
      ]) {
        expect(l.contains('{'), isFalse);
        expect(l, contains(shot.state));
      }
    });
  }

  test('shotTexts 缺字段时报格式错误', () {
    expect(
      () => parseStorySegments(
        '{"shotTexts":{"artLabel":"x"},"segments":[]}',
      ),
      throwsA(isA<Exception>()),
    );
  });
}
