// PH-IN-24 E2：故事脚本数据化后的解析与格式校验。
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:lelexue_physics/story/story_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('story-index 解析并指向存在的故事段', () async {
    final idx = parseStoryIndex(await rootBundle.loadString(storyIndexAsset));
    expect(idx['ch02-sound-application'], (
      file: 'story-ch02-echo.json',
      segment: 2,
    ));
    for (final id in idx.keys) {
      expect(await loadLevelStory(id), isNotNull, reason: id);
    }
    expect(await loadLevelStory('ch01-nope'), isNull);
  });

  test('story-index 格式错误抛 LevelFormatException', () {
    expect(() => parseStoryIndex('{}'), throwsA(isA<LevelFormatException>()));
    expect(
      () => parseStoryIndex(
        '{"levels":{"a":{"story":"x.json","segment":-1}}}',
      ),
      throwsA(isA<LevelFormatException>()),
    );
  });

  const ok =
      '{"segments":[{"id":"X1","title":"t","level":"L","shots":'
      '[{"state":"X1-S0","seconds":6,"scene":"s","subtitle":"字幕","lamp":"idle"}]}]}';

  test('合法数据可解析', () {
    final segs = parseStorySegments(ok);
    expect(segs.single.id, 'X1');
    expect(segs.single.shots.single.seconds, 6);
  });

  test('灯灯状态无效时抛 LevelFormatException', () {
    expect(
      () => parseStorySegments(ok.replaceAll('idle', 'dance')),
      throwsA(isA<LevelFormatException>()),
    );
  });

  test('缺 segments 或时长非正时抛 LevelFormatException', () {
    expect(() => parseStorySegments('{}'), throwsA(isA<LevelFormatException>()));
    expect(
      () => parseStorySegments(ok.replaceAll('"seconds":6', '"seconds":0')),
      throwsA(isA<LevelFormatException>()),
    );
  });
}
