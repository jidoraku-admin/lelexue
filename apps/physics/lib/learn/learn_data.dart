// 学习关数据（PH-IN-15，设计 physics-learn-first-design 第 2 节）：
// <册根>/learn/chNN.json（路径经 physicsLearn 由目录给出），一章一个文件、一节一条；数据由 PH-IN-16/17 提供。
import 'dart:convert';

import 'package:shared/explain/explain.dart' show ExplainDemoSpec;
import 'package:shared/explain/explain_demo.dart' show validateExplainDemo;

import '../core/catalog.dart';
import '../core/physics_assets.dart';
import '../data/option_shuffle.dart';

enum LearnScreenType { phenomenon, sim, card, check, keypoints }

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

  /// 答错重放的屏号（从 0 起），也是练习页「回到学习」的落点。
  final int replayScreen;
}

class LearnScreen {
  const LearnScreen({
    required this.type,
    required this.text,
    this.shotKey,
    this.simId,
    this.formula,
    this.check,
    this.keyPoints = const [],
    this.visual,
    this.figure,
    this.scene,
  });

  final LearnScreenType type;
  final String text;
  final String? shotKey;
  final String? simId;
  final String? formula;
  final LearnCheck? check;
  final List<String> keyPoints;

  /// 本屏配的小演示（PH-IN-102）：共通演示模板名＋数据，校验通过才有；sim 屏用 simId，不需要。
  final ExplainDemoSpec? visual;

  /// 本屏配图：册根下已有插图的相对路径（如 `art/ch01.svg`）；缺省为 null。PH-IN-157。
  final String? figure;

  /// 本课情景图：`assets/pep/g8a/learn/scenes/<课键>.jpg`，只放在情景屏（第 1 屏）正文上方，示意图 figure 另放在其下。
  final String? scene;

  /// 本屏有图或可拖/点的演示：有合法 visual，或本身是 sim 屏。
  bool get hasVisual => visual != null || figure != null || (simId != null && simId!.isNotEmpty);
}

class LearnLesson {
  const LearnLesson({required this.lessonId, required this.screens, this.goal});

  final String lessonId;
  final List<LearnScreen> screens;

  /// 本课学习目标（「学完你能……」，原创短句）；缺省为 null，不显示。
  final String? goal;

  /// 本节要点（最后一屏 keypoints）；没有则为空。
  List<String> get keyPoints {
    for (final s in screens.reversed) {
      if (s.type == LearnScreenType.keypoints) return s.keyPoints;
    }
    return const [];
  }
}

String? _goal(Object? v) {
  final t = v is String ? v.trim() : '';
  return t.isEmpty ? null : t;
}

/// 解析一章学习数据；格式不对抛 [FormatException]。
List<LearnLesson> parseLearnChapter(String raw) {
  try {
    final m = jsonDecode(raw) as Map<String, dynamic>;
    var checkNo = 0; // 本章第几道小检查：答案位置按序号轮换（PH-IN-67）
    return [
      for (final l in m['lessons'] as List)
        LearnLesson(
          lessonId: (l as Map<String, dynamic>)['lessonId'] as String,
          goal: _goal(l['goal']),
          screens: [
            for (final s in l['screens'] as List)
              _parseScreen(s as Map<String, dynamic>, () => checkNo++),
          ],
        ),
    ];
  } catch (e) {
    throw FormatException('学习数据格式错误：$e');
  }
}

ExplainDemoSpec? _visual(Object? raw) {
  final v = ExplainDemoSpec.tryFromJson(raw);
  return v != null && validateExplainDemo(v).isEmpty ? v : null;
}

LearnScreen _parseScreen(Map<String, dynamic> s, int Function() nextCheck) {
  final c = s['check'] as Map<String, dynamic>?;
  final sh = c == null
      ? null
      : shuffleOptions(
          c['stem'] as String,
          (c['options'] as List).cast<String>(),
          c['answer'] as int,
          slot: nextCheck(),
        );
  return LearnScreen(
    type: LearnScreenType.values.byName(s['type'] as String),
    text: (s['text'] as String?) ?? '',
    shotKey: s['shotKey'] as String?,
    simId: s['simId'] as String?,
    formula: s['formula'] as String?,
    check: c == null
        ? null
        : LearnCheck(
            stem: c['stem'] as String,
            options: sh!.options,
            answer: sh.answer,
            replayScreen: (c['replayScreen'] as int?) ?? 0,
          ),
    keyPoints: ((s['keyPoints'] as List?) ?? const []).cast<String>(),
    visual: _visual(s['visual']),
    figure: s['figure'] as String?,
    scene: s['scene'] as String?,
  );
}

/// 读取全部章的学习数据：键为课键（`chNN-lM`）。章文件缺失或损坏时该章为空，不拦练习。
Future<Map<String, LearnLesson>> loadLearnData({
  Future<String> Function(String asset) read = loadPhysicsString,
}) async {
  final out = <String, LearnLesson>{};
  for (var ch = 1; ch <= PhysicsCatalog.current.unitCount; ch++) {
    final name = PhysicsCatalog.current.unitKey(ch);
    try {
      final raw = await read(physicsLearn('$name.json'));
      for (final l in parseLearnChapter(raw)) {
        out[l.lessonId] = l;
      }
    } catch (_) {
      // 该章暂无学习数据。
    }
  }
  return out;
}
