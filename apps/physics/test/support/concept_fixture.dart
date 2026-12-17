import 'dart:io';

import 'package:lelexue_physics/core/physics_assets.dart';

import 'package:lelexue_physics/story/race_story.dart';
import 'package:lelexue_physics/story/story_data.dart';

/// 测试用：从 assets/pep/g8a/data/concept-ch01-k.json 读取 K1～K6 概念段（PH-IN-24 E3）。
final List<StorySegment> _segments = parseStorySegments(
  File(physicsData('concept-ch01-k.json')).readAsStringSync(),
);
StorySegment _k(String id) => _segments.firstWhere((s) => s.id == id);

final k1RulerSegment = _k('K1');
final k2TimeSegment = _k('K2');
final k3ReferenceSegment = _k('K3');
final k4SpeedSegment = _k('K4');
final k5UniformSegment = _k('K5');
final k6InclineSegment = _k('K6');
