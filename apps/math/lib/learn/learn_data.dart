// 学习关数据（MA-46-b，按 MA-RV-79 定稿第 2 节）：解析 assets/pep/g3a/learn/unitNN.json。
import 'dart:convert';

import 'package:shared/question/choice_shuffle.dart';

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
    this.demoSteps = const [],
    this.check,
    this.keyPoints = const [],
    this.visual,
    this.kps = const [],
  });
  final String type; // scene|demo|method|check|keypoints
  final String text;
  final String? demoKind;

  /// 「steps」演示的分步文字，点一次「动一动」多显示一步。
  final List<String> demoSteps;
  final LearnCheck? check;
  final List<String> keyPoints;

  /// 本屏配图或可拖演示编号（MA-130）；见 learn_visual.dart。
  final String? visual;

  /// 本屏讲的知识点（完整编号，MA-204）；旧数据没有时为空。
  final List<String> kps;
}

class LearnLesson {
  const LearnLesson(this.lessonId, this.screens, {this.kpNames = const {}});
  final String lessonId;
  final List<LearnScreen> screens;

  /// 本课知识点名称（完整编号 → 名称，原创概括，MA-208 课末小结用）。
  final Map<String, String> kpNames;

  List<String> get keyPoints => [
    for (final s in screens)
      if (s.type == 'keypoints') ...s.keyPoints,
  ];

  /// 答错某知识点后要回看的屏（MA-204）：优先讲该点的「方法」屏，其次讲该点的演示屏，再其次任何讲该点的屏
  /// （不含检查屏和「本课要点」总览）；都没有就回本课第一屏，不崩。
  int screenFor(String kpId) {
    int firstOf(bool Function(LearnScreen) ok) =>
        screens.indexWhere((s) => s.kps.contains(kpId) && ok(s));
    final method = firstOf((s) => s.type == 'method');
    if (method >= 0) return method;
    // 没有「方法」屏时，先回演示屏（比情景引入屏更具体），再回其他讲该点的屏。
    final demo = firstOf((s) => s.type == 'demo');
    if (demo >= 0) return demo;
    final explain = firstOf(
      (s) => s.type != 'keypoints' && s.type != 'check',
    );
    if (explain >= 0) return explain;
    return 0;
  }

  /// 玩法页答错后要回看的屏：先找讲同一种操作的「动一动」演示屏（如展开图→unfold、
  /// 刻度尺→ruler、分数→fraction），再回本课知识点的方法屏（[screenFor]）。
  /// [gameKind] 为 LessonStepKind 的名字；[kpIds] 为本课知识点。
  int screenForGame(String gameKind, Iterable<String> kpIds) {
    final kinds = _gameDemoKinds[gameKind] ?? const <String>[];
    final own = kpIds.toSet();
    for (final k in kinds) {
      final i = screens.indexWhere(
        (s) =>
            s.type == 'demo' &&
            s.demoKind == k &&
            (s.kps.isEmpty || s.kps.any(own.contains)),
      );
      if (i >= 0) return i;
    }
    // 没有同类演示屏：本课第一个有「方法」屏的知识点；都没有回到第一个知识点。
    for (final kp in kpIds) {
      final i = screenFor(kp);
      if (i > 0) return i;
    }
    return 0;
  }
}

/// 各玩法对应的学页「动一动」演示种类（按优先级）。
const Map<String, List<String>> _gameDemoKinds = {
  'net': ['unfold'],
  'length': ['ruler', 'steps'],
  'ruler': ['ruler'],
  'measure': ['scale', 'weigh'],
  'expr': ['steps', 'brackets'],
  'fraction': ['fraction'],
  'fractionOps': ['fraction', 'steps'],
  'angle': ['angle'],
  'findAngle': ['angle'],
  'geometry': ['line', 'compass'],
  'pairing': ['steps', 'code'],
  'placeValue': ['vertical', 'blocks'],
  'sumPick': ['steps', 'blocks', 'estimate', 'fraction'],
  'tilePlace': ['fraction', 'blocks', 'vertical', 'steps'],
  'lineClear': ['fraction', 'blocks', 'vertical', 'steps'],
};

/// 学页检查题选项排布（MA-91）：数据里答案多在第 1 项，按题干种子做确定性洗牌
/// 并重映射 answer，同一题每次顺序相同；答案越界时原样返回。
({List<String> options, int answer}) shuffleCheckOptions(
  String stem,
  List<String> options,
  int answer,
) {
  if (answer < 0 || answer >= options.length || options.length < 2) {
    return (options: options, answer: answer);
  }
  if (options.length > 6) return (options: options, answer: answer);
  // MA-93：改用共通 shuffleChoiceOptions（Web 与 VM 序列一致）。
  final r = shuffleChoiceOptions(
    questionId: stem,
    options: options,
    answerIndexes: [answer],
  );
  return (options: r.options, answer: r.answerIndex);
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
          final stem = '${c['stem']}';
          final shuffled = shuffleCheckOptions(stem, [
            for (final o in c['options'] as List) '$o',
          ], c['answer'] as int);
          check = LearnCheck(
            stem: stem,
            options: shuffled.options,
            answer: shuffled.answer,
            replayScreen: (c['replayScreen'] as int?) ?? 0,
          );
        }
        screens.add(
          LearnScreen(
            type: s['type'] as String,
            text: s['text'] as String,
            demoKind: s['demoKind'] as String?,
            visual: s['visual'] as String?,
            demoSteps: [
              for (final k in (s['demoSteps'] as List? ?? const [])) '$k',
            ],
            check: check,
            keyPoints: [
              for (final k in (s['keyPoints'] as List? ?? const [])) '$k',
            ],
            kps: [for (final k in (s['kps'] as List? ?? const [])) '$k'],
          ),
        );
      }
      if (screens.isEmpty) continue;
      final names = l['kpNames'];
      out[l['lessonId'] as String] = LearnLesson(
        l['lessonId'] as String,
        screens,
        kpNames: names is Map
            ? {for (final e in names.entries) '${e.key}': '${e.value}'}
            : const {},
      );
    }
    return out;
  } catch (_) {
    return const {};
  }
}
