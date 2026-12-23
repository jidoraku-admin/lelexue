/// 每课学习关脚本（EN-T-244，依据 docs/product/english-learn-first-design.md 第 1、2 节）。
///
/// 数据在 `assets/learn/<unit>.json`（EN-T-245）。这里只做解析，不含界面。
library;

import '../data/english_edition.dart';
import 'option_shuffle.dart';

import 'dart:convert';

enum LearnScreenType { scene, vocab, pattern, check }

class LearnCheck {
  const LearnCheck({
    required this.prompt,
    required this.options,
    required this.answer,
    required this.replayScreen,
  });

  final String prompt;
  final List<String> options;
  final int answer;

  /// 答错后回看的屏下标（0 起）。
  final int replayScreen;
}

class LearnScreen {
  const LearnScreen({
    required this.type,
    required this.text,
    this.words = const [],
    this.check,
  });

  final LearnScreenType type;
  final String text;
  final List<String> words;
  final LearnCheck? check;
}

class LessonScript {
  const LessonScript({
    required this.lessonId,
    required this.screens,
    required this.keyPoints,
    this.goal,
  });

  final String lessonId;

  /// 本课学习目标（「学完你能……」），课数据里的可选字段；缺省不显示。
  final String? goal;
  final List<LearnScreen> screens;
  final List<String> keyPoints;
}

/// 单元代码（如 "Unit 1"）→ 学习数据文件路径；格式不对返回 null。
String? learnScriptAsset(String unitCode) {
  final m = RegExp(
    r'^unit\s*(\d+)$',
    caseSensitive: false,
  ).firstMatch(unitCode.trim());
  return m == null
      ? null
      : '${englishEditionBase('assets/learn')}/unit${m.group(1)}.json';
}

/// 解析学习数据，返回「课号 → 脚本」。课号取自 lessonId 末尾的 `-l<N>`。
Map<int, LessonScript> parseLearnScripts(String source) {
  final root = jsonDecode(source) as Map<String, dynamic>;
  final out = <int, LessonScript>{};
  for (final raw in (root['lessons'] as List? ?? const [])) {
    final l = raw as Map<String, dynamic>;
    final id = l['lessonId'] as String;
    final m = RegExp(r'-(?:l(\d+)|([a-z]))$').firstMatch(id);
    if (m == null) continue;
    // 课号：旧数据 `-l<N>`；PEP 数据 `-a`、`-b`… 依次对应 1、2…
    final lessonNo = m.group(1) != null
        ? int.parse(m.group(1)!)
        : m.group(2)!.codeUnitAt(0) - 0x60;
    final screens = <LearnScreen>[];
    for (final rs in (l['screens'] as List)) {
      final s = rs as Map<String, dynamic>;
      final type = LearnScreenType.values.asNameMap()[s['type']];
      if (type == null) continue;
      LearnCheck? check;
      final c = s['check'];
      if (c is Map<String, dynamic>) {
        final sh = shuffleOptions(
          '${s['text']}|${c['prompt']}',
          (c['options'] as List).cast<String>(),
          c['answer'] as int,
        );
        check = LearnCheck(
          prompt: c['prompt'] as String,
          options: sh.options,
          answer: sh.answerIndex,
          replayScreen: (c['replayScreen'] as int?) ?? 0,
        );
      }
      screens.add(
        LearnScreen(
          type: type,
          text: s['text'] as String,
          words: ((s['words'] ?? const []) as List).cast<String>(),
          check: check,
        ),
      );
    }
    out[lessonNo] = LessonScript(
      lessonId: id,
      screens: screens,
      keyPoints: (l['keyPoints'] as List).cast<String>(),
      goal: switch (l['goal']) {
        final String g when g.trim().isNotEmpty => g.trim(),
        _ => null,
      },
    );
  }
  return out;
}
