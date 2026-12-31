// CH-88：把本科每课讲解数据（chinese-explain-clips.json，CH-85）转成共通讲解播放器（S-63-c）要的 ExplainLesson。
// 只做数据转换，不含课本原文；成片未定稿或清单条目不全时，播放器自动走文字讲解兜底。
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared/explain/explain.dart';

import 'asset_paths.dart';

/// 讲解数据文件的资源键。
List<String> explainAssetKeys({
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) => chineseAssetKeys(
  'chinese-explain-clips.json',
  edition: edition,
  volume: volume,
);

/// 解析为「课号 → 讲解」。每课取 lessons[].clips 引用的第一条可用片（A 片：读句想画面）的三问与片段；
/// 坏条目跳过，不抛错。课号取 lessonId 里 `-l<N>`（如 u2-l7 → 7）。
Map<int, ExplainLesson> parseChineseExplain(
  Map<String, dynamic> data, {
  Map<String, dynamic>? manifest,
}) {
  final film = parseFilmManifest(manifest);
  final byId = <String, Map<String, dynamic>>{
    for (final c in (data['clips'] as List? ?? const []))
      if (c is Map && c['id'] is String)
        c['id'] as String: Map<String, dynamic>.from(c),
  };
  final out = <int, ExplainLesson>{};
  for (final l in (data['lessons'] as List? ?? const [])) {
    if (l is! Map) continue;
    final lessonId = l['lessonId'];
    final no = lessonId is String
        ? int.tryParse(RegExp(r'-l(\d+)$').firstMatch(lessonId)?.group(1) ?? '')
        : null;
    if (no == null) continue;
    for (final ref in (l['clips'] as List? ?? const [])) {
      final c = byId[ref];
      if (c == null) continue;
      final clip = c['clip'] is Map ? c['clip'] as Map : const {};
      final lesson = ExplainLesson.tryFromJson({
        'lessonId': lessonId,
        'title': '${l['title'] ?? '本课'}：讲一讲',
        'script': c['three'],
        'clips': [
          {
            'id': c['id'],
            'lessonId': lessonId,
            'scriptPath': '',
            // 占位成片不播放：videoPath 留空，文字讲解兜底。
            // CH-145：有成片清单时以清单为准（只有「已定稿」才播，换版本只改清单）。
            'videoPath': manifest != null
                ? (film[no]?['file'] ?? '')
                : (clip['filePlaceholder'] == true ? '' : (clip['file'] ?? '')),
            'reviewedBy': film[no]?['reviewedBy'],
            'reviewedAt': film[no]?['reviewedAt'],
            'durationSec': clip['maxSeconds'] ?? 0,
            'captions': c['voiceover'] ?? const [],
          },
        ],
      });
      if (lesson != null) {
        out[no] = lesson;
        break;
      }
    }
  }
  return out;
}

/// 决定 0095 第 4 条：讲解片凭自查定稿放行（与数学、英语、物理、化学一致）时，
/// 清单「审核人」一栏写的固定标记。不是人名，不代填真人签名。
const chineseSelfCheckMark = '自查定稿，未经真人签字';

/// 同上，清单「审核时间」一栏写定稿日期占位。这是定稿日期，不是真人审核时间。
const chineseSelfCheckAt = '2026-12-26';

/// 清单条目是否可放行：状态「已定稿」，带版本、文件名、字幕文件，审核人与审核时间都是非空字符串。
bool _isFinalEntry(Map e) {
  if (e['status'] != '已定稿') return false;
  bool text(Object? v) => v is String && v.trim().isNotEmpty;
  return e['version'] != null &&
      text(e['file']) &&
      text(e['captions']) &&
      text(e['reviewedBy']) &&
      text(e['reviewedAt']);
}

/// 成片清单（chinese-film-manifest.json，CH-145）→「课号 → 已定稿成片条目」。
/// 只收状态「已定稿」且带版本、文件名、字幕文件、审核人与审核时间（都须是非空字符串）的条目；其余一律视为待片，不进表。
/// 审核人一栏是真人签名，或固定标记 [chineseSelfCheckMark]（决定 0095 第 4 条，凭自查定稿放行）；
/// 标记条目的审核时间是定稿日期占位 [chineseSelfCheckAt]，不是真人审核时间。
/// 成片须人看移到 S-45-z（决定 0078 第 1 条），正式对外上线前仍须真人看过。
Map<int, Map<String, dynamic>> parseFilmManifest(
  Map<String, dynamic>? manifest,
) {
  final out = <int, Map<String, dynamic>>{};
  for (final l in (manifest?['lessons'] as List? ?? const [])) {
    if (l is! Map || l['lessonNo'] is! int) continue;
    final e = l['explain'];
    if (e is! Map || !_isFinalEntry(e)) continue;
    out[l['lessonNo'] as int] = Map<String, dynamic>.from(e);
  }
  return out;
}

/// 单元级讲解片（决定 0095：导读、园地、习作等不属于某一课的整部片）：
/// 清单 `unitFilms` →「单元号 → 该单元已定稿的讲解片」，按清单顺序。
/// 每部转成共通讲解播放器要的 [ExplainLesson]；没有成片的、写得不全的一律不进表。
/// 文字兜底只有一句片名说明，不含课本原文。
Map<int, List<ExplainLesson>> parseUnitFilms(Map<String, dynamic>? manifest) {
  final out = <int, List<ExplainLesson>>{};
  var n = 0;
  for (final f in (manifest?['unitFilms'] as List? ?? const [])) {
    if (f is! Map || f['unit'] is! int) continue;
    final e = f['film'];
    final title = f['title'];
    if (e is! Map || !_isFinalEntry(e) || title is! String || title.isEmpty) {
      continue;
    }
    n++;
    final unit = f['unit'] as int;
    final id = 'u$unit-unit-film-$n';
    final lesson = ExplainLesson.tryFromJson({
      'lessonId': id,
      'title': title,
      'script': {
        'what': '这部片子讲「$title」。',
        'why': '先看一遍片子，再回到课里练，心里更有数。',
        'demo': '边看边想，看不明白可以暂停、重看。',
      },
      'clips': [
        {
          'id': e['clipId'] ?? id,
          'lessonId': id,
          'scriptPath': '',
          'videoPath': e['file'],
          'reviewedBy': e['reviewedBy'],
          'reviewedAt': e['reviewedAt'],
          'durationSec': e['durationSec'] ?? 0,
        },
      ],
    });
    if (lesson != null) (out[unit] ??= []).add(lesson);
  }
  return out;
}

/// 秒数显示成 m:ss（片段入口上的起止提示）。
String filmClock(double sec) {
  final t = sec.round();
  return '${t ~/ 60}:${(t % 60).toString().padLeft(2, '0')}';
}

/// 从整部片里截一段做成讲解（只放起止秒之间）。文字兜底只有一句说明，不含课本原文。
/// [file] 为整部片的文件；没有 [file]、起止不成立或审核信息不全时返回 null。
ExplainLesson? explainSegment({
  required String id,
  required String title,
  required String? file,
  required String? reviewedBy,
  required String? reviewedAt,
  required double startSec,
  required double endSec,
}) {
  if (file == null || file.trim().isEmpty || endSec <= startSec) return null;
  return ExplainLesson.tryFromJson({
    'lessonId': id,
    'title': title,
    'script': {
      'what': '这一段讲「$title」。',
      'why': '先看这一段，再回到课里练，心里更有数。',
      'demo': '边看边想，看不明白可以暂停、重看。',
    },
    'clips': [
      {
        'id': id,
        'lessonId': id,
        'scriptPath': '',
        'videoPath': file,
        'reviewedBy': reviewedBy,
        'reviewedAt': reviewedAt,
        'durationSec': (endSec - startSec).round(),
        'startSec': startSec,
        'endSec': endSec,
      },
    ],
  });
}

/// 本课讲解片里的一段（如古诗三首，每首一屏）；本课没有已定稿的片时返回 null。
ExplainLesson? lessonFilmSegment(
  ExplainLesson? base, {
  required String id,
  required String title,
  required double startSec,
  required double endSec,
}) {
  final c = base?.playableClip;
  if (c == null) return null;
  return explainSegment(
    id: id,
    title: title,
    file: c.videoPath,
    reviewedBy: c.reviewedBy,
    reviewedAt: c.reviewedAt?.toIso8601String(),
    startSec: startSec,
    endSec: endSec,
  );
}

/// 清单 `lessonSegments` →「课号 → 本课要点所在的单元园地片段」。
/// 每条用 `clipId` 找到 `unitFilms` 里已定稿的整部片，再取 startSec～endSec 一段；
/// 找不到片、片未定稿或起止不成立的条目跳过，不进表。
Map<int, List<ExplainLesson>> parseLessonSegments(
  Map<String, dynamic>? manifest,
) {
  final films = <String, Map>{};
  for (final f in (manifest?['unitFilms'] as List? ?? const [])) {
    if (f is! Map || f['film'] is! Map) continue;
    final e = f['film'] as Map;
    if (_isFinalEntry(e) && e['clipId'] is String) {
      films[e['clipId'] as String] = e;
    }
  }
  final out = <int, List<ExplainLesson>>{};
  for (final s in (manifest?['lessonSegments'] as List? ?? const [])) {
    if (s is! Map || s['lesson'] is! int || s['title'] is! String) continue;
    final e = films[s['clipId']];
    final a = s['startSec'], b = s['endSec'];
    if (e == null || a is! num || b is! num) continue;
    final lesson = s['lesson'] as int;
    final seg = explainSegment(
      id: 'l$lesson-segment-${(out[lesson]?.length ?? 0) + 1}',
      title: s['title'] as String,
      file: e['file'] as String?,
      reviewedBy: e['reviewedBy'] as String?,
      reviewedAt: e['reviewedAt'] as String?,
      startSec: a.toDouble(),
      endSec: b.toDouble(),
    );
    if (seg != null) (out[lesson] ??= []).add(seg);
  }
  return out;
}

/// 成片清单的资源键。
List<String> filmManifestAssetKeys({
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) => chineseAssetKeys(
  'chinese-film-manifest.json',
  edition: edition,
  volume: volume,
);

/// 读取并解析；没有数据或读取失败时返回空表（页面只是没有讲解块，不拦学习）。
Future<Map<int, ExplainLesson>> loadChineseExplain([
  AssetBundle? bundle,
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
]) async {
  final b = bundle ?? rootBundle;
  Map<String, dynamic>? manifest;
  for (final key in filmManifestAssetKeys(edition: edition, volume: volume)) {
    try {
      manifest = jsonDecode(await b.loadString(key)) as Map<String, dynamic>;
      break;
    } catch (_) {}
  }
  for (final key in explainAssetKeys(edition: edition, volume: volume)) {
    try {
      return parseChineseExplain(
        jsonDecode(await b.loadString(key)) as Map<String, dynamic>,
        manifest: manifest,
      );
    } catch (_) {}
  }
  return const {};
}

/// 读取「课里的园地片段」；没有数据或读取失败时返回空表（课页只是没有这一栏）。
Future<Map<int, List<ExplainLesson>>> loadChineseLessonSegments([
  AssetBundle? bundle,
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
]) async {
  final b = bundle ?? rootBundle;
  for (final key in filmManifestAssetKeys(edition: edition, volume: volume)) {
    try {
      return parseLessonSegments(
        jsonDecode(await b.loadString(key)) as Map<String, dynamic>,
      );
    } catch (_) {}
  }
  return const {};
}

/// 读取单元级讲解片；没有数据或读取失败时返回空表（单元页只是没有这一栏）。
Future<Map<int, List<ExplainLesson>>> loadChineseUnitFilms([
  AssetBundle? bundle,
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
]) async {
  final b = bundle ?? rootBundle;
  for (final key in filmManifestAssetKeys(edition: edition, volume: volume)) {
    try {
      return parseUnitFilms(
        jsonDecode(await b.loadString(key)) as Map<String, dynamic>,
      );
    } catch (_) {}
  }
  return const {};
}
