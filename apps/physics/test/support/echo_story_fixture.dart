// 测试夹具：从数据文件同步读取回声山谷故事（PH-IN-24 · E2，代码里不再有故事常量）。
import 'dart:io';

import 'package:lelexue_physics/story/race_story.dart';
import 'package:lelexue_physics/story/story_data.dart';

final List<StorySegment> echoStory = parseStorySegments(
  File('assets/data/story/echo.json').readAsStringSync(),
);
