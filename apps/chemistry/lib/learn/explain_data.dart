import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared/explain/explain.dart';

import '../content/chemistry_edition.dart';

/// 讲解数据（C-IN-37）：读 C-IN-35 的 explain_scripts.json，转成共通 S-63-c 的 [ExplainLesson]。
/// 键为课 shortId（如 u02.l1）。成片未出（status 非 ready）时不给片，播放器走文字兜底。
String explainAssetPath() => chemistryAssetPath('learn/explain_scripts.json');

typedef ExplainLibrary = Map<String, ExplainLesson>;

ExplainLibrary parseExplainScripts(
  String raw,
  String Function(String) shortIdOf,
) {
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
    if (c is Map && c['status'] == 'ready') {
      final clip = ExplainClip.tryFromJson({
        'id': id,
        'lessonId': id,
        'scriptPath': '',
        'videoPath': c['videoPath'] ?? '',
        'durationSec': c['durationSec'],
        'reviewedBy': c['reviewedBy'],
        'reviewedAt': c['reviewedAt'],
        'captions': c['narration'] ?? const [],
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
    return parseExplainScripts(
      await bundle.loadString(explainAssetPath()),
      shortIdOf,
    );
  } catch (_) {
    return const {};
  }
}
