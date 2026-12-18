// 动画故事数据解析（PH-IN-24 E2：故事脚本在 assets/pep/g8a/data/story-*.json，不在 Dart 里）。
// 镜头渲染保留在 race_story.dart / concept_player.dart。
import 'dart:convert';

import '../core/physics_assets.dart';
import '../data/choice_level.dart' show LevelFormatException;
import '../lamp/lamp_mascot.dart';
import 'race_story.dart';

/// 解析故事文件的 `segments`；格式不符合时抛 [LevelFormatException]。
List<StorySegment> parseStorySegments(String source) {
  final root = jsonDecode(source);
  if (root is! Map<String, dynamic>) {
    throw LevelFormatException('故事文件须为对象');
  }
  final raw = root['segments'];
  if (raw is! List || raw.isEmpty) {
    throw LevelFormatException('segments 须为非空数组');
  }
  final textsRaw = root['shotTexts'];
  Map<String, String>? shotTexts;
  if (textsRaw != null) {
    if (textsRaw is! Map<String, dynamic>) {
      throw LevelFormatException('shotTexts 须为对象');
    }
    shotTexts = {
      for (final k in const ['artLabel', 'placeholderLabel', 'placeholderTag'])
        k: _str(textsRaw[k], 'shotTexts.$k'),
    };
  }
  final out = <StorySegment>[];
  for (var i = 0; i < raw.length; i++) {
    final w = 'segments[$i]';
    final m = raw[i];
    if (m is! Map<String, dynamic>) throw LevelFormatException('$w 须为对象');
    final shotsRaw = m['shots'];
    if (shotsRaw is! List || shotsRaw.isEmpty) {
      throw LevelFormatException('$w.shots 须为非空数组');
    }
    final shots = <StoryShot>[];
    for (var j = 0; j < shotsRaw.length; j++) {
      final sw = '$w.shots[$j]';
      final s = shotsRaw[j];
      if (s is! Map<String, dynamic>) throw LevelFormatException('$sw 须为对象');
      final seconds = s['seconds'];
      if (seconds is! int || seconds <= 0) {
        throw LevelFormatException('$sw.seconds 须为正整数');
      }
      final lampName = _str(s['lamp'], '$sw.lamp');
      final lamp = LampState.values.where((v) => v.name == lampName);
      if (lamp.isEmpty) {
        throw LevelFormatException('$sw.lamp 不是有效状态：$lampName');
      }
      shots.add(
        StoryShot(
          _str(s['state'], '$sw.state'),
          seconds,
          _str(s['scene'], '$sw.scene'),
          _str(s['subtitle'], '$sw.subtitle'),
          lamp.first,
          art: s['art'] is String ? s['art'] as String : null,
          texts: shotTexts,
        ),
      );
    }
    out.add(
      StorySegment(
        _str(m['id'], '$w.id'),
        _str(m['title'], '$w.title'),
        _str(m['level'], '$w.level'),
        shots,
      ),
    );
  }
  return out;
}

String _str(Object? v, String where) {
  if (v is! String || v.isEmpty) {
    throw LevelFormatException('$where 须为非空字符串');
  }
  return v;
}

/// 回声山谷故事文件（第二章，PH-206）。
String get echoStoryAsset => physicsData('story-ch02-echo.json');

/// 读取回声山谷故事的全部段（读取或格式失败时抛异常）。
Future<List<StorySegment>> loadEchoStory() async =>
    parseStorySegments(await loadPhysicsString(echoStoryAsset));

/// 雾凇工坊故事文件（第三章，PH-306）。
String get frostStoryAsset => physicsData('story-ch03-frost.json');

/// 读取雾凇工坊故事的全部段（读取或格式失败时抛异常）。
Future<List<StorySegment>> loadFrostStory() async =>
    parseStorySegments(await loadPhysicsString(frostStoryAsset));

/// 宝石称重故事文件（第六章，PH-605）。
String get gemStoryAsset => physicsData('story-ch06-gem.json');

/// 读取宝石称重故事的全部段（读取或格式失败时抛异常）。
Future<List<StorySegment>> loadGemStory() async =>
    parseStorySegments(await loadPhysicsString(gemStoryAsset));

/// 第三章配音资源路径（PH-306，Piper 生成，决定 0068）：分镜号 F1-S1 → assets/voice/ch3/f1-s1.mp3。
String frostVoiceAsset(String shotState) =>
    'assets/voice/ch3/${shotState.toLowerCase()}.mp3';

/// 显微花园故事文件（第五章，PH-504）。
String get gardenStoryAsset => physicsData('story-ch05-garden.json');

/// 读取显微花园故事的全部段（读取或格式失败时抛异常）。
Future<List<StorySegment>> loadGardenStory() async =>
    parseStorySegments(await loadPhysicsString(gardenStoryAsset));

/// 镜子迷宫故事文件（第四章，PH-406）。
String get mirrorMazeStoryAsset => physicsData('story-ch04-mirror-maze.json');

/// 读取镜子迷宫故事的全部段（读取或格式失败时抛异常）。
Future<List<StorySegment>> loadMirrorMazeStory() async =>
    parseStorySegments(await loadPhysicsString(mirrorMazeStoryAsset));

/// 赛道测速故事文件（第一章，PH-114）。
String get raceStoryAsset => physicsData('story-ch01-race.json');

/// 读取赛道测速故事的全部段（读取或格式失败时抛异常）。
Future<List<StorySegment>> loadRaceStory() async =>
    parseStorySegments(await loadPhysicsString(raceStoryAsset));

/// 第一章概念动画 K1～K6 镜头表文件（PH-IN-24 E3）。
String get conceptChapter1Asset => physicsData('concept-ch01-k.json');

/// 读取第一章某个概念动画段（id 为 K1～K6）；读取、格式失败或找不到时抛异常。
Future<StorySegment> loadConceptSegment(String id) async {
  final all = parseStorySegments(await loadPhysicsString(conceptChapter1Asset));
  return all.firstWhere(
    (s) => s.id == id,
    orElse: () => throw LevelFormatException('概念段不存在：$id'),
  );
}

/// 同 [loadConceptSegment]，失败返回 null（概念动画只是可选观看，失败不影响作答）。
Future<StorySegment?> loadConceptOrNull(String id) async {
  try {
    return await loadConceptSegment(id);
  } catch (_) {
    return null;
  }
}

/// 关卡 id→故事段索引文件（PH-IN-24 E2，故事段挂接不写在 Dart 里）。
String get storyIndexAsset => physicsData('story-index.json');

/// 解析索引，返回 关卡 id → (故事文件名, 段序号)；格式不符抛 [LevelFormatException]。
Map<String, ({String file, int segment})> parseStoryIndex(String source) {
  final root = jsonDecode(source);
  final levels = root is Map<String, dynamic> ? root['levels'] : null;
  if (levels is! Map<String, dynamic>) {
    throw LevelFormatException('story-index 须含 levels 对象');
  }
  final out = <String, ({String file, int segment})>{};
  levels.forEach((id, v) {
    if (v is! Map<String, dynamic>) throw LevelFormatException('$id 须为对象');
    final seg = v['segment'];
    if (seg is! int || seg < 0) {
      throw LevelFormatException('$id.segment 须为非负整数');
    }
    out[id] = (file: _str(v['story'], '$id.story'), segment: seg);
  });
  return out;
}

/// 取某关卡对应的故事段；索引无此关卡、读取失败或段序号越界时返回 null（故事只是可选观看）。
Future<StorySegment?> loadLevelStory(String levelId) async {
  try {
    final index = parseStoryIndex(await loadPhysicsString(storyIndexAsset));
    final entry = index[levelId];
    if (entry == null) return null;
    final segs = parseStorySegments(
      await loadPhysicsString(physicsData(entry.file)),
    );
    return entry.segment < segs.length ? segs[entry.segment] : null;
  } catch (_) {
    return null;
  }
}
