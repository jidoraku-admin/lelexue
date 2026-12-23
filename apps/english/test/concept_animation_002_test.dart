import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/concept_animation_002.dart';
import 'package:lelexue_english/domain/story_player.dart';

void main() {
  test('超长、不可跳过被发现', () {
    const long = StorySegment(
      title: 'x',
      cues: [SubtitleCue(shot: 'a', duration: Duration(seconds: 90), zh: 'b')],
    );
    expect(validateConcept(long, skippable: false).length, 2);
  });
}
