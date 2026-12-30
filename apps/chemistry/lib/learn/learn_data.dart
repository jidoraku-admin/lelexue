import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import '../content/option_shuffle.dart';

import '../content/chemistry_edition.dart';
import '../content/chemistry_catalog.dart';

/// 学习关数据（C-IN-12，设计 docs/product/chemistry-learn-first-design.md 第 2 节）。
/// 文件：assets/<版本>/<册>/learn/unit01.json … unit07.json；文件头写 source 与 authored_by（0048）。
enum LearnScreenType { phenomenon, labdemo, card, check, keypoints }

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

  /// 答错后重放的屏号（0 起），也是练习页「回到学习」的落点。
  final int replayScreen;
}

class LearnScreen {
  const LearnScreen({
    required this.type,
    required this.text,
    this.animKey,
    this.labId,
    this.safety,
    this.check,
    this.keyPoints = const [],
  });
  final LearnScreenType type;
  final String text;
  final String? animKey;
  final String? labId;
  final String? safety;
  final LearnCheck? check;
  final List<String> keyPoints;
}

class LearnLesson {
  const LearnLesson({
    required this.lessonId,
    required this.screens,
    this.illustration,
    this.goal,
  });

  /// 本课学习目标「学完你能……」（C-IN-26）；缺省不显示。数据驱动，原创短句。
  final String? goal;

  /// 本课配图相对路径（相对本册 assets 根）；缺省用学科主插画（视觉 v2 §4）。
  final String? illustration;

  String get illustrationAssetPath =>
      chemistryAssetPath(illustration ?? chemistryLessonFallbackIllustration);

  /// 对齐课表 id，如 chemistry.g9.v1.u02.l2；[shortId] 为 u02.l2。
  final String lessonId;
  final List<LearnScreen> screens;

  String get shortId => chemistryCatalog.shortId(lessonId);

  List<String> get keyPoints => [
    for (final s in screens)
      if (s.type == LearnScreenType.keypoints) ...s.keyPoints,
  ];

  /// 答错「回到学习」的落点（C-IN-284）：在讲解屏（现象、卡片）里找与 [text]
  /// （题干、解释、正确选项）共用汉字对最多的一屏，返回屏号（0 起）；
  /// 一对也对不上时返回 null，由调用方退回第一个小检查所指的屏。
  int? screenFor(String text) {
    final want = _bigrams(text);
    if (want.isEmpty) return null;
    int? best;
    var bestScore = 0;
    for (var i = 0; i < screens.length; i++) {
      final s = screens[i];
      if (s.type != LearnScreenType.card &&
          s.type != LearnScreenType.phenomenon) {
        continue;
      }
      final have = _bigrams(s.text);
      var score = 0;
      want.forEach((k, n) {
        final m = have[k];
        if (m != null) score += n < m ? n : m;
      });
      if (score > bestScore) {
        bestScore = score;
        best = i;
      }
    }
    return best;
  }
}

/// 只留汉字，相邻两字成对计数（标点、字母、数字不参与）。
Map<String, int> _bigrams(String text) {
  final chars = [
    for (final r in text.runes)
      if (r >= 0x4e00 && r <= 0x9fff) String.fromCharCode(r),
  ];
  final out = <String, int>{};
  for (var i = 0; i + 1 < chars.length; i++) {
    final k = chars[i] + chars[i + 1];
    out[k] = (out[k] ?? 0) + 1;
  }
  return out;
}

/// 缺图回退：学科主插画（相对本册 assets 根）。
const String chemistryLessonFallbackIllustration = 'images/chemistry_main.svg';

/// 课 shortId → 学习数据。
typedef LearnLibrary = Map<String, LearnLesson>;

Never _bad(String m) => throw FormatException('学习数据：$m');

LearnLibrary parseLearnUnit(String raw) {
  final root = jsonDecode(raw);
  if (root is! Map<String, dynamic>) _bad('根必须是对象');
  if ((root['source'] as String?)?.isNotEmpty != true) _bad('缺 source');
  if (root['authored_by'] != 'ai' && root['authored_by'] != 'human') {
    _bad('authored_by 必须是 ai 或 human');
  }
  if (root['lessons'] is! List) _bad('lessons 必须是数组');
  final out = <String, LearnLesson>{};
  final slots = SlotBalancer(
    (root['unit'] as int?) ?? 0,
  ); // 学页小检查正确项位置均衡（C-IN-64）
  for (final l in root['lessons'] as List) {
    final id = (l as Map<String, dynamic>)['lessonId'] as String?;
    if (id == null) _bad('缺 lessonId');
    final screens = <LearnScreen>[];
    for (final s in l['screens'] as List) {
      final m = s as Map<String, dynamic>;
      final type = LearnScreenType.values.asNameMap()[m['type']];
      if (type == null) _bad('未知屏类型 ${m['type']}（$id）');
      LearnCheck? check;
      if (m['check'] is Map<String, dynamic>) {
        final c = m['check'] as Map<String, dynamic>;
        final opts = (c['options'] as List).cast<String>();
        final ans = c['answer'] as int;
        if (ans < 0 || ans >= opts.length) _bad('小检查答案无效（$id）');
        final sh = placeOptions(
          '$id#${screens.length}',
          opts,
          ans,
          slots.next(opts.length),
        );
        check = LearnCheck(
          stem: c['stem'] as String,
          options: sh.options,
          answer: sh.answerIndex,
          replayScreen: (c['replayScreen'] as int?) ?? 0,
        );
      }
      if (type == LearnScreenType.check && check == null) {
        _bad('check 屏缺 check（$id）');
      }
      screens.add(
        LearnScreen(
          type: type,
          text: (m['text'] as String?) ?? '',
          animKey: m['animKey'] as String?,
          labId: m['labId'] as String?,
          safety: m['safety'] as String?,
          check: check,
          keyPoints: ((m['keyPoints'] as List?) ?? const []).cast<String>(),
        ),
      );
    }
    if (screens.isEmpty) _bad('课没有屏（$id）');
    for (final s in screens) {
      if (s.check != null && s.check!.replayScreen >= screens.length) {
        _bad('replayScreen 越界（$id）');
      }
    }
    final goal = l['goal'];
    if (goal != null && goal is! String) _bad('goal 必须是字符串（$id）');
    final ill = l['illustration'];
    if (ill != null && ill is! String) _bad('illustration 必须是字符串（$id）');
    final lesson = LearnLesson(
      lessonId: id,
      screens: screens,
      illustration: ill as String?,
      goal: goal is String && goal.trim().isNotEmpty ? goal.trim() : null,
    );
    out[lesson.shortId] = lesson;
  }
  return out;
}

String learnAssetPath(int unit) =>
    chemistryAssetPath('learn/unit${unit.toString().padLeft(2, '0')}.json');

/// 读取全部单元的学习数据；某单元文件缺失或损坏时只少该单元（不影响练习入口）。
Future<LearnLibrary> loadLearnLibrary(AssetBundle bundle) async {
  final out = <String, LearnLesson>{};
  // 单元数取自目录（单元清单），不写死。
  final count = chemistryCatalog.unitTitles.keys.fold<int>(
    0,
    (m, k) => k > m ? k : m,
  );
  for (var n = 1; n <= count; n++) {
    try {
      out.addAll(parseLearnUnit(await bundle.loadString(learnAssetPath(n))));
    } catch (_) {
      continue;
    }
  }
  return out;
}
