import 'dart:io';

import 'package:lelexue_physics/story/race_story.dart';
import 'package:lelexue_physics/story/story_data.dart';

/// 测试用：从 assets/pep/g8a/data/story-ch04-mirror-maze.json 读取镜子迷宫故事（PH-IN-24）。
final List<StorySegment> mirrorMazeStory = parseStorySegments(
  File('assets/pep/g8a/data/story-ch04-mirror-maze.json').readAsStringSync(),
);
