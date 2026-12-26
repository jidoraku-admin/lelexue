import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/story_repository.dart';

void main() {
  test('EN-T-544 故事开场英语旁白：清单、分镜里的英语台词、代码里的镜头集合一致', () {
    final shots = <String>{};
    for (var u = 2; u <= 6; u++) {
      final d =
          jsonDecode(
                File('assets/data/pep/story_open_u$u.json').readAsStringSync(),
              )
              as Map<String, dynamic>;
      for (final seg in d['segments'] as List) {
        for (final c in (seg as Map)['cues'] as List) {
          if (((c as Map)['en'] as String).isNotEmpty) shots.add(c['shot'] as String);
        }
      }
    }
    expect(StoryRepository.pepOpenVoiceShots, shots);
    final manifest =
        jsonDecode(
              File('../../docs/data/english-pep-story-open-voice.json')
                  .readAsStringSync(),
            )
            as Map<String, dynamic>;
    expect({for (final l in manifest['lines'] as List) (l as Map)['shot']}, shots);
    expect(StoryRepository.pepOpenVoice('o2-1'), isNull);
    expect(StoryRepository.pepOpenVoice('o6-2'), 'voice/story/o6-2.mp3');
  });
}
