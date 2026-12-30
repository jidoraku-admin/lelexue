import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';

/// 重点句型页的「慢读」、附录里的句型按钮：模板写法要有对应音频（正常与慢速），否则点了没声音。
void main() {
  test('speakableText：斜杠连读、空格线只读前半', () {
    expect(speakableText('Hello! / Hi!'), 'Hello! Hi!');
    expect(speakableText("I'm ___."), "I'm");
    expect(speakableText("No, it's my ___."), "No, it's my");
    expect(speakableText('Run, run, run like a ___.'), 'Run, run, run like a');
    expect(speakableText('Bye!'), 'Bye!');
  });

  test('本单元重点句型：每条的正常档与慢速档都有音频', () {
    final idx = (jsonDecode(
      File('assets/audio/audio_index.json').readAsStringSync(),
    ) as Map<String, dynamic>).keys.toSet();
    final units =
        (jsonDecode(
              File('assets/data/pep/unit_sentences.json').readAsStringSync(),
            ) as Map<String, dynamic>)['units']
            as Map<String, dynamic>;
    final miss = <String>[];
    for (final list in units.values) {
      for (final s in (list as List).cast<String>()) {
        final t = speakableText(s);
        if (!idx.contains(s) && !idx.contains(t)) miss.add(s);
        if (!idx.contains('slow|$s') && !idx.contains('slow|$t')) {
          miss.add('slow|$s');
        }
      }
    }
    expect(miss, isEmpty);
  });

  test('慢速音频目录已登记进 pubspec（否则线上 404、慢读没声音）', () {
    final y = File('pubspec.yaml').readAsStringSync();
    expect(y, contains('- assets/audio/slow/'));
    expect(y, contains('- assets/voice/story/'));
  });
}
