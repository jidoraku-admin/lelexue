// 故事数据解析（PH-IN-24 · E2）：格式错误抛 StoryFormatException，信息写明字段。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/story/story_data.dart';

import 'support/echo_story_fixture.dart';

String _one(String shot) =>
    '{"segments":[{"id":"X1","title":"t","level":"L","shots":[$shot]}]}';

void main() {
  test('回声山谷数据读入 4 段，每段 5 镜', () {
    expect(echoStory.length, 4);
    expect(echoStory.map((s) => s.shots.length), everyElement(5));
  });

  test('合法镜头可解析', () {
    final s = parseStorySegments(
      _one('{"state":"X1-S0","seconds":8,"scene":"a","subtitle":"b","lamp":"hint"}'),
    );
    expect(s.single.shots.single.seconds, 8);
  });

  for (final c in <String, String>{
    '不是 JSON': 'oops',
    '根节点不是对象': '[]',
    '缺少 segments': '{}',
    '未知灯灯状态':
        '{"segments":[{"id":"X1","title":"t","level":"L","shots":[{"state":"s","seconds":1,"scene":"a","subtitle":"b","lamp":"zzz"}]}]}',
    '秒数不是正整数':
        '{"segments":[{"id":"X1","title":"t","level":"L","shots":[{"state":"s","seconds":0,"scene":"a","subtitle":"b","lamp":"idle"}]}]}',
    '缺少 shots': '{"segments":[{"id":"X1","title":"t","level":"L"}]}',
  }.entries) {
    test('${c.key}抛 StoryFormatException', () {
      expect(
        () => parseStorySegments(c.value),
        throwsA(isA<StoryFormatException>()),
      );
    });
  }
}
