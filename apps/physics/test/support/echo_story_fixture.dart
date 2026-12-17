import 'dart:io';

import 'package:lelexue_physics/story/race_story.dart';
import 'package:lelexue_physics/story/story_data.dart';

/// 测试用：从 assets/pep/g8a/data/story-ch02-echo.json 读取回声山谷故事（PH-IN-24）。
final List<StorySegment> echoStory = parseStorySegments(
  File('assets/pep/g8a/data/story-ch02-echo.json').readAsStringSync(),
);
