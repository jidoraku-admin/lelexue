// MA-113：成片清单（docs/data/math-film-manifest.json 的应用内副本）接入学习页。
// 换版本只改清单数据；待片或缺条目时不改动讲解数据，播放器走文字兜底。
import 'package:shared/explain/explain_all.dart';

const mathFilmManifestPath = 'assets/pep/g3a/learn/film_manifest.json';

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
        // 清单里的「已定稿」即人看通过；清单暂不记签名与时间，用占位值满足播放门槛。
        reviewedBy: '成片清单（已定稿）',
        reviewedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        // 决定 0095：单元片挂到多课时只放本课这一段；没填就从头放。
        start: ExplainClip.secToDuration(e['startSec']),
        end: ExplainClip.secToDuration(e['endSec']),
      ),
    ],
  );
}
