// 学页讲解（PH-IN-40）：读本册 explain/explain_scripts.json，转成共通讲解片段播放器（S-63-c）的数据。
// 缺片（clip 未出片或未人看）时播放器显示文字讲解兜底；本文件不含任何一课的内容。
import 'dart:convert';

import 'package:shared/explain/explain.dart';
import 'package:shared/explain/explain_demo.dart';

import '../core/catalog.dart';
import '../core/physics_assets.dart';

/// 本册讲解数据路径：`<册根>/explain/<name>`。
String physicsExplain(String name) =>
    '${PhysicsCatalog.current.root}explain/$name';

ExplainDemoSpec? _validDemo(ExplainDemoSpec? d) =>
    d != null && validateExplainDemo(d).isEmpty ? d : null;

/// 解析物理讲解脚本；坏条目跳过。键为课键（如 `ch01-l1`）。
Map<String, ExplainLesson> parseExplainScripts(String raw) {
  final out = <String, ExplainLesson>{};
  try {
    final j = jsonDecode(raw);
    if (j is! Map) return out;
    for (final e in (j['lessons'] as List? ?? const [])) {
      if (e is! Map) continue;
      final id = e['lessonId'];
      final script = ExplainScript.tryFromJson(e['script']);
      if (id is! String || script == null) continue;
      out[id] = ExplainLesson(
        lessonId: id,
        title: (e['topic'] as String?) ?? id,
        script: script,
        // 成片须人看后才有 videoPath/reviewedBy；本数据尚无，播放器走文字兜底。
        clips: [?ExplainClip.tryFromJson(e['clipManifest'])],
        // 演示模板按数据取：课带 demoSpec（模板名＋数据）且校验通过才显示。
        demo: _validDemo(ExplainDemoSpec.tryFromJson(e['demoSpec'])),
      );
    }
  } catch (_) {}
  return out;
}

/// 决定 0095 第 4 条：成片清单「已定稿」即放行时，审核人一栏写的固定标记（不是人名，不代填真人签名）。
const physicsSelfCheckMark = '自查定稿，未经真人签字';

/// 按成片清单（PH-IN-89）覆盖各课成片：只有「已定稿」且带文件名与字幕的条目才给出成片路径；
/// 待片或坏条目保持原样（播放器走文字讲解兜底）。换版本只改清单数据。
Map<String, ExplainLesson> applyFilmManifest(
  Map<String, ExplainLesson> scripts,
  String manifestRaw,
) {
  try {
    final j = jsonDecode(manifestRaw);
    if (j is! Map) return scripts;
    final at = DateTime.tryParse('${j['updated']}');
    final out = Map<String, ExplainLesson>.of(scripts);
    for (final l in (j['lessons'] as List? ?? const [])) {
      if (l is! Map) continue;
      final id = l['lessonId'];
      final e = l['explain'];
      final base = out[id];
      if (id is! String || base == null || e is! Map) continue;
      final file = (e['file'] as String?) ?? '';
      if (e['status'] != '已定稿' ||
          file.isEmpty ||
          ((e['subtitleFile'] as String?) ?? '').isEmpty) {
        continue;
      }
      out[id] = ExplainLesson(
        lessonId: id,
        title: base.title,
        script: base.script,
        clips: [
          ExplainClip(
            id: '$id-v${e['version']}',
            lessonId: id,
            scriptPath: '',
            videoPath: file,
            duration: Duration.zero,
            reviewedBy: physicsSelfCheckMark,
            reviewedAt: at ?? DateTime.fromMillisecondsSinceEpoch(0),
            // 决定 0095：单元片挂到多课时只放本课这一段；没填就从头放。
            start: ExplainClip.secToDuration(e['startSec']),
            end: ExplainClip.secToDuration(e['endSec']),
          ),
        ],
        demo: base.demo,
      );
    }
    return out;
  } catch (_) {
    return scripts;
  }
}

Future<Map<String, ExplainLesson>> loadExplainScripts() async {
  try {
    final scripts = parseExplainScripts(
      await loadPhysicsString(physicsExplain('explain_scripts.json')),
    );
    try {
      return applyFilmManifest(
        scripts,
        await loadPhysicsString(physicsExplain('film_manifest.json')),
      );
    } catch (_) {
      return scripts;
    }
  } catch (_) {
    return {};
  }
}
