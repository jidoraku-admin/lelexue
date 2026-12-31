// MA-113：成片清单（docs/data/math-film-manifest.json 的应用内副本）接入学习页。
// 换版本只改清单数据；待片或缺条目时不改动讲解数据，播放器走文字兜底。
import 'package:shared/explain/explain_all.dart';

import '../catalog/math_catalog.dart';

const mathFilmManifestPath = 'assets/pep/g3a/learn/film_manifest.json';

/// 当前册的成片清单路径；目录未装时用默认册（三上）。
String mathFilmManifestPathFor() => MathCatalogRegistry.isInstalled
    ? '${MathCatalogRegistry.current.assetBase}/learn/film_manifest.json'
    : mathFilmManifestPath;

/// 决定 0095 第 4 条：成片清单「已定稿」即放行时，审核人一栏写的固定标记（不是人名，不代填真人签名）。
const mathSelfCheckMark = '自查定稿，未经真人签字';

/// 按课读取讲解片条目：lessonId → 条目（status/version/file/subtitle，可选 startSec/endSec）。
Map<String, Map<String, dynamic>> parseFilmExplainEntries(Object? raw) {
  final out = <String, Map<String, dynamic>>{};
  if (raw is! Map) return out;
  for (final u in (raw['units'] as List? ?? const [])) {
    if (u is! Map) continue;
    for (final l in (u['lessons'] as List? ?? const [])) {
      if (l is! Map) continue;
      final id = l['lessonId'];
      final e = l['explainFilm'];
      if (id is String && e is Map) out[id] = Map<String, dynamic>.from(e);
    }
  }
  return out;
}

/// 本课另外的讲解片（一课两部片，如第 7 单元第 5 课的「比赛场次」）：lessonId → [{title, status, file, …}]。
Map<String, List<Map<String, dynamic>>> parseFilmExtraEntries(Object? raw) {
  final out = <String, List<Map<String, dynamic>>>{};
  if (raw is! Map) return out;
  for (final u in (raw['units'] as List? ?? const [])) {
    if (u is! Map) continue;
    for (final l in (u['lessons'] as List? ?? const [])) {
      if (l is! Map) continue;
      final id = l['lessonId'];
      final extra = l['extraFilms'];
      if (id is! String || extra is! List) continue;
      out[id] = [
        for (final e in extra)
          if (e is Map && e['title'] is String) Map<String, dynamic>.from(e),
      ];
    }
  }
  return out;
}

/// 条目为「已定稿」且带文件名时，给讲解课补上可播放的片；否则原样返回（文字兜底）。
ExplainLesson applyFilmEntry(ExplainLesson lesson, Map<String, dynamic>? e) {
  if (e == null || e['status'] != '已定稿') return lesson;
  final file = e['file'];
  if (file is! String || file.trim().isEmpty) return lesson;
  return ExplainLesson(
    lessonId: lesson.lessonId,
    title: lesson.title,
    script: lesson.script,
    demo: lesson.demo,
    clips: [
      ExplainClip(
        id: (e['workId'] as String?) ?? lesson.lessonId,
        lessonId: lesson.lessonId,
        scriptPath: '',
        videoPath: file,
        duration: Duration.zero,
        // 决定 0095 第 4 条：凭自查定稿放行，只写固定标记；清单不记签名与时间，时间用占位值。
        reviewedBy: mathSelfCheckMark,
        reviewedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        // 决定 0095：单元片挂到多课时只放本课这一段；没填就从头放。
        start: ExplainClip.secToDuration(e['startSec']),
        end: ExplainClip.secToDuration(e['endSec']),
        // 一课的内容在片里被别的课隔开时，清单写 moreSegments，放完第一段自动接下一段。
        more: ExplainSegment.listFromJson(e['moreSegments']),
      ),
    ],
  );
}
