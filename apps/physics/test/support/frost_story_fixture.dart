import 'dart:io';

import 'package:lelexue_physics/story/race_story.dart';
import 'package:lelexue_physics/story/story_data.dart';

/// 测试用：从 assets/pep/g8a/data/story-ch03-frost.json 读取雾凇工坊故事（PH-IN-24）。
final List<StorySegment> frostStory = parseStorySegments(
  File('assets/pep/g8a/data/story-ch03-frost.json').readAsStringSync(),
);
