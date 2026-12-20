// 学习关数据（MA-46-b，按 MA-RV-79 定稿第 2 节）：解析 assets/pep/g3a/learn/unitNN.json。
import 'dart:convert';

class LearnCheck {
  const LearnCheck({
    required this.stem,
    required this.options,
    required this.answer,
    required this.replayScreen,
  });
  final String stem;
  final List<String> options;
  final int answer;
  final int replayScreen;
}

class LearnScreen {
  const LearnScreen({
    required this.type,
    required this.text,
    this.demoKind,
    this.check,
    this.keyPoints = const [],
  });
  final String type; // scene|demo|method|check|keypoints
  final String text;
  final String? demoKind;
  final LearnCheck? check;
  final List<String> keyPoints;
}

class LearnLesson {
  const LearnLesson(this.lessonId, this.screens, {this.goal});
  final String lessonId;

  /// 本课学习目标短句（「学完你能……」，MA-51）；数据缺省时为 null，不显示。
  final String? goal;
  final List<LearnScreen> screens;

  List<String> get keyPoints => [
    for (final s in screens)
      if (s.type == 'keypoints') ...s.keyPoints,
  ];
}

/// 解析一个单元的学习数据，按 lessonId 索引；损坏时返回空表（该课隐藏「学」）。
Map<String, LearnLesson> parseLearnUnit(String raw) {
  try {
    final m = jsonDecode(raw);
    if (m is! Map || m['lessons'] is! List) return const {};
    final out = <String, LearnLesson>{};
    for (final l in m['lessons'] as List) {
      if (l is! Map || l['lessonId'] is! String || l['screens'] is! List) {
        continue;
      }
      final screens = <LearnScreen>[];
      for (final s in l['screens'] as List) {
        if (s is! Map || s['type'] is! String || s['text'] is! String) continue;
        LearnCheck? check;
        final c = s['check'];
        if (c is Map && c['options'] is List && c['answer'] is int) {
          check = LearnCheck(
            stem: '${c['stem']}',
            options: [for (final o in c['options'] as List) '$o'],
            answer: c['answer'] as int,
            replayScreen: (c['replayScreen'] as int?) ?? 0,
          );
        }
        screens.add(
          LearnScreen(
            type: s['type'] as String,
            text: s['text'] as String,
            demoKind: s['demoKind'] as String?,
            check: check,
            keyPoints: [
              for (final k in (s['keyPoints'] as List? ?? const [])) '$k',
            ],
          ),
        );
      }
      if (screens.isEmpty) continue;
      out[l['lessonId'] as String] = LearnLesson(
        l['lessonId'] as String,
        screens,
        goal: _cleanGoal(l['goal']),
      );
    }
    return out;
  } catch (_) {
    return const {};
  }
}

String? _cleanGoal(Object? v) {
  if (v is! String) return null;
  final t = v.trim();
  return t.isEmpty ? null : t;
}
