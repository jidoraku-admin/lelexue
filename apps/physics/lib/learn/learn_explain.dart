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

Future<Map<String, ExplainLesson>> loadExplainScripts() async {
  try {
    return parseExplainScripts(
      await loadPhysicsString(physicsExplain('explain_scripts.json')),
    );
  } catch (_) {
    return {};
  }
}
