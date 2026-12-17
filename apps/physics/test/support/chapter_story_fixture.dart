import 'dart:io';

import 'package:lelexue_physics/story/race_story.dart';
import 'package:lelexue_physics/story/story_data.dart';

/// 测试用：从 assets/data/story-ch05-garden.json 读取显微花园故事（PH-IN-24）。
final List<StorySegment> gardenStory = parseStorySegments(
  File(gardenStoryAsset).readAsStringSync(),
);

/// 测试用：从 assets/data/story-ch06-gem.json 读取宝石称重故事（PH-IN-24）。
final List<StorySegment> gemStory = parseStorySegments(
  File(gemStoryAsset).readAsStringSync(),
);
