import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared/explain/explain.dart';
import 'package:shared/story_film/story_film.dart';

import '../content/chemistry_edition.dart';

/// 讲解数据（C-IN-37）：读 C-IN-35 的 explain_scripts.json，转成共通 S-63-c 的 [ExplainLesson]。
/// 键为课 shortId（如 u02.l1）。成片未出（status 非 ready）时不给片，播放器走文字兜底。
String explainAssetPath() => chemistryAssetPath('learn/explain_scripts.json');

typedef ExplainLibrary = Map<String, ExplainLesson>;

/// 决定 0095 第 4 条：成片清单「已定稿」即放行时，审核人一栏写的固定标记（不是人名）。
const chemistrySelfCheckMark = '自查定稿，未经真人签字';

/// 同上，审核时间一栏：清单不记真人审核时间，用定稿日期占位（不是真人审核时间）。
const chemistrySelfCheckAt = '2026-12-26T00:00:00Z';

/// 成片清单（C-IN-89）：lessonId → explainFilm。成片版本以清单为准，换版本只改清单数据。
String filmManifestAssetPath() =>
    chemistryAssetPath('learn/film_manifest.json');

Map<String, Map> parseFilmManifest(String? raw) {
  final out = <String, Map>{};
  if (raw == null) return out;
  try {
    final root = jsonDecode(raw);
    if (root is! Map) return out;
    for (final e in (root['lessons'] as List? ?? const [])) {
      if (e is Map && e['lessonId'] is String && e['explainFilm'] is Map) {
        out[e['lessonId'] as String] = e['explainFilm'] as Map;
      }
    }
  } catch (_) {}
  return out;
}

/// 绪论片（u00，选看）：清单里的 introFilm；没有或字段不对时为 null，不显示入口。
/// 与 docs/data/chemistry-film-manifest.json 的 unitFilms[u00] 同一部片，换版本两处同改。
StoryFilm? parseIntroFilm(String? raw) {
  if (raw == null) return null;
  try {
    final root = jsonDecode(raw);
    if (root is! Map) return null;
    return StoryFilm.tryFromJson(root['introFilm']);
  } catch (_) {
    return null;
  }
}

/// 绪论片挂在哪一课的学页上（第一课题的第一屏）。
const chemistryIntroFilmLessonShortId = 'u01.l1';

ExplainLibrary parseExplainScripts(
  String raw,
  String Function(String) shortIdOf, {
  String? manifestRaw,
}) {
  final film = parseFilmManifest(manifestRaw);
  final hasManifest = film.isNotEmpty;
  final out = <String, ExplainLesson>{};
  final root = jsonDecode(raw);
  if (root is! Map) return out;
  for (final l in (root['lessons'] as List? ?? const [])) {
    if (l is! Map) continue;
    final script = ExplainScript.tryFromJson(l['script']);
    final id = l['lessonId'];
    if (script == null || id is! String) continue;
    final clips = <ExplainClip>[];
    final c = l['clip'];
    final f = film[id];
    // 有清单时以清单为准：待片/缺条目不给片（走文字兜底）；已定稿就放行，用清单里带版本的文件名。
    // 决定 0095 第 4 条：凭自查定稿放行，审核人只写固定标记，不写人名、不代填真人签名；
    // 成片须人看移到 S-45-z（0078 第 1 条），正式对外上线前仍须真人看过。
    final file = f == null ? null : f['fileName'];
    if (hasManifest &&
        f != null &&
        f['status'] == '已定稿' &&
        file is String &&
        file.isNotEmpty) {
      final clip = ExplainClip.tryFromJson({
        'id': id,
        'lessonId': id,
        'scriptPath': '',
        'videoPath': file,
        // 讲解稿里的时长与旁白是出片前的占位稿，和定稿片对不上，不带（片内已压字幕）。
        'reviewedBy': chemistrySelfCheckMark,
        'reviewedAt': chemistrySelfCheckAt,
        // 决定 0095：单元片挂到多课时只放本课这一段；没填就从头放。
        'startSec': f['startSec'],
        'endSec': f['endSec'],
      });
      if (clip != null) clips.add(clip);
    } else if (!hasManifest && c is Map && c['status'] == 'ready') {
      // 没有清单时沿用讲解稿里的片（须 ready 且带审核人与审核时间）。
      final clip = ExplainClip.tryFromJson({
        'id': id,
        'lessonId': id,
        'scriptPath': '',
        'videoPath': c['videoPath'] ?? '',
        'durationSec': c['durationSec'],
        'reviewedBy': c['reviewedBy'],
        'reviewedAt': c['reviewedAt'],
        'captions': c['narration'] ?? const [],
        // 决定 0095：单元片挂到多课时只放本课这一段；没填就从头放。
        'startSec': f == null ? null : f['startSec'],
        'endSec': f == null ? null : f['endSec'],
      });
      if (clip != null) clips.add(clip);
    }
    out[shortIdOf(id)] = ExplainLesson(
      lessonId: id,
      title: '',
      script: script,
      clips: clips,
      // 演示模板按数据取：课带 demoSpec（模板名＋数据）才显示。
      demo: ExplainDemoSpec.tryFromJson(l['demoSpec']),
    );
  }
  return out;
}

Future<ExplainLibrary> loadExplainLibrary(
  AssetBundle bundle,
  String Function(String) shortIdOf,
) async {
  try {
    String? manifest;
    try {
      manifest = await bundle.loadString(filmManifestAssetPath());
    } catch (_) {}
    return parseExplainScripts(
      await bundle.loadString(explainAssetPath()),
      shortIdOf,
      manifestRaw: manifest,
    );
  } catch (_) {
    return const {};
  }
}
