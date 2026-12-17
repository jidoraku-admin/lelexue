import 'dart:io';

import 'package:lelexue_physics/story/race_story.dart';
import 'package:lelexue_physics/story/story_data.dart';

/// 测试用：从 assets/pep/g8a/data/story-ch06-gem.json 读取宝石称重故事（PH-IN-24）。
final List<StorySegment> gemStory = parseStorySegments(
  File('assets/pep/g8a/data/story-ch06-gem.json').readAsStringSync(),
);
