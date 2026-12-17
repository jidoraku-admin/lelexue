import 'dart:io';

import 'package:lelexue_physics/story/race_story.dart';
import 'package:lelexue_physics/story/story_data.dart';

StorySegment _read(String asset) =>
    parseStorySegments(File(asset).readAsStringSync()).first;

/// 测试用：从 assets/data/concept-*.json 读取概念动画镜头表（PH-IN-24）。
final StorySegment k1RulerSegment = _read(conceptK1Asset);
final StorySegment k2TimeSegment = _read(conceptK2Asset);
final StorySegment k3ReferenceSegment = _read(conceptK3Asset);
final StorySegment k4SpeedSegment = _read(conceptK4Asset);
final StorySegment k5UniformSegment = _read(conceptK5Asset);
final StorySegment k6InclineSegment = _read(conceptK6Asset);
