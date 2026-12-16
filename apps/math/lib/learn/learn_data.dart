// 学习关数据（MA-46-b，依据 docs/product/math-learn-first-design.md 第 2 节）。
// 数据文件 assets/learn/unitNN.json 一课一条；本文件只解析，不含课本原文。
import 'dart:convert';

/// 屏类型。
enum LearnScreenType { scene, demo, method, check, keypoints }

/// 小检查（不计分）。答错重放 [replayScreen] 屏。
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
    this.text = '',
    this.demoKind,
    this.check,
    this.keyPoints = const [],
  });
  final LearnScreenType type;
  final String text;
  final String? demoKind;
  final LearnCheck? check;
  final List<String> keyPoints;
}

class LearnLesson {
  const LearnLesson({required this.lessonId, required this.screens});
  final String lessonId;
  final List<LearnScreen> screens;

  /// 最后的要点屏内容（收入知识卡册）；没有则为空。
  List<String> get keyPoints {
    for (final s in screens.reversed) {
      if (s.type == LearnScreenType.keypoints) return s.keyPoints;
    }
    return const [];
  }
}

/// 解析一个单元的学习数据；格式不对的课跳过，整体不对返回空表。
Map<String, LearnLesson> parseLearnUnit(String source) {
  final Object? decoded;
  try {
    decoded = jsonDecode(source);
  } catch (_) {
    return const {};
  }
  if (decoded is! Map || decoded['lessons'] is! List) return const {};
  final out = <String, LearnLesson>{};
  for (final e in decoded['lessons'] as List) {
    final lesson = _parseLesson(e);
    if (lesson != null) out[lesson.lessonId] = lesson;
  }
  return out;
}

LearnLesson? _parseLesson(Object? e) {
  if (e is! Map || e['lessonId'] is! String || e['screens'] is! List) {
    return null;
  }
  final screens = <LearnScreen>[];
  for (final s in e['screens'] as List) {
    if (s is! Map) return null;
    final type = LearnScreenType.values.asNameMap()[s['type']];
    if (type == null) return null;
    LearnCheck? check;
    final c = s['check'];
    if (c is Map) {
      final opts = c['options'];
      if (c['stem'] is! String ||
          opts is! List ||
          opts.isEmpty ||
          c['answer'] is! int) {
        return null;
      }
      check = LearnCheck(
        stem: c['stem'] as String,
        options: [for (final o in opts) o.toString()],
        answer: c['answer'] as int,
        replayScreen: c['replayScreen'] is int ? c['replayScreen'] as int : 0,
      );
    }
    screens.add(
      LearnScreen(
        type: type,
        text: s['text'] is String ? s['text'] as String : '',
        demoKind: s['demoKind'] is String ? s['demoKind'] as String : null,
        check: check,
        keyPoints: s['keyPoints'] is List
            ? [for (final k in s['keyPoints'] as List) k.toString()]
            : const [],
      ),
    );
  }
  if (screens.isEmpty) return null;
  return LearnLesson(lessonId: e['lessonId'] as String, screens: screens);
}

/// 课的 lessonId，如 `math.g3.v1.u02.l02`。
String lessonIdOf(int unitNo, int lessonNo) {
  final u = unitNo.toString().padLeft(2, '0');
  final l = lessonNo.toString().padLeft(2, '0');
  return 'math.g3.v1.u$u.l$l';
}
