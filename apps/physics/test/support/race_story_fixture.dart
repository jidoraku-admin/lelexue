import 'dart:io';

import 'package:lelexue_physics/story/race_story.dart';
import 'package:lelexue_physics/story/story_data.dart';

/// 测试用：从 assets/data/story-ch01-race.json 读取赛道测速故事（PH-IN-24）。
final List<StorySegment> raceStory = parseStorySegments(
  File('assets/data/story-ch01-race.json').readAsStringSync(),
);
