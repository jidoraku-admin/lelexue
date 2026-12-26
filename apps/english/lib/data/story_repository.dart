import 'dart:convert';

import 'english_assets.dart';

import '../domain/story_player.dart';

/// 从 assets/data/pep/story_open_u1.json 读取 Unit 1 故事段（分镜 6.1 的 5 段 29 镜）。
/// 字幕与时长与 docs/product/english-u1-storyboard.md 一致。
class StoryRepository {
  const StoryRepository();

  static const u1Path = 'assets/data/pep/story_open_u1.json';

  /// 单元数据路径对应的故事数据路径：各单元读同目录 story_open_uN.json
  /// （第 1 单元即 [u1Path]）；没有故事的单元返回 null（决定 0082：按单元数据路径推出，不写死版本）。
  static String? storyPathFor(String unitAssetPath) {
    final m = RegExp(r'^(.*/)unit(\d+)\.json$').firstMatch(unitAssetPath);
    if (m == null) return null;
    final n = int.parse(m.group(2)!);
    return '${m.group(1)}story_open_u$n.json';
  }

  Future<List<StorySegment>> load([String path = u1Path]) async =>
      parse(await englishBundle.loadString(path));

  static List<StorySegment> parse(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return [
      for (final s in (j['segments'] as List).cast<Map<String, dynamic>>())
        StorySegment(
          title: s['title'] as String,
          cues: [
            for (final c in (s['cues'] as List).cast<Map<String, dynamic>>())
              SubtitleCue(
                shot: c['shot'] as String,
                duration: Duration(seconds: c['seconds'] as int),
                en: c['en'] as String,
                zh: c['zh'] as String,
              ),
          ],
        ),
    ];
  }

  /// 镜头图与配音的资源路径（图内无文字；部分镜头无配音）。
  /// 开场镜头（open-N，EN-T-018）放在 story/opening/，其余为 Unit 1 镜头。
  /// PEP 三上第 2–6 单元开场镜头（o<单元>-<序号>，EN-T-271）放在 story/pep/。
  static final _pepShot = RegExp(r'^o\d+-\d+$');
  static String artPath(String shot) {
    if (_pepShot.hasMatch(shot)) return 'assets/art/story/pep/$shot.svg';
    return shot.startsWith('open-')
        ? 'assets/art/story/opening/$shot.svg'
        : 'assets/art/story/u1/$shot.svg';
  }

  static String voiceName(String shot) => 'voice/u1/$shot.mp3';

  /// PEP 第 2–6 单元故事开场的英语旁白（docs/data/english-pep-story-open-voice.json，共 7 句）。
  /// 其余分镜是中文旁白，没有中文声线，只出字幕：返回 null，不去读不存在的文件。
  static const Set<String> pepOpenVoiceShots = {
    'o2-2',
    'o3-2',
    'o4-2',
    'o4-3',
    'o5-2',
    'o6-2',
    'o6-3',
  };

  static String? pepOpenVoice(String shot) =>
      pepOpenVoiceShots.contains(shot) ? 'voice/story/$shot.mp3' : null;
}
