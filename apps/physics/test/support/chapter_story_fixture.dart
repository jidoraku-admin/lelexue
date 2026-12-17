import 'dart:io';

import 'package:lelexue_physics/story/race_story.dart';
import 'package:lelexue_physics/story/story_data.dart';

/// 测试用：从 assets/pep/g8a/data/story-ch05-garden.json 读取显微花园故事（PH-IN-24）。
final List<StorySegment> gardenStory = parseStorySegments(
  File(gardenStoryAsset).readAsStringSync(),
);
