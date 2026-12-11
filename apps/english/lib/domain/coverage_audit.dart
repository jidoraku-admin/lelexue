import 'dart:convert';

import 'grammar_note.dart';
import 'unit.dart';
import 'unit_loader.dart';

/// 覆盖率审计（v0.16 §6.3）：单元的每个词汇、每个句型都要映射到至少一个关卡，
/// 没有映射的项目视为缺陷。
///
/// 映射规则：
/// - 词汇：某个关卡里有以该词出题的认词题（题目 id 为 `w-<词>` 或 `wz-<词>`）。
/// - 句型：句型按「 / 」拆成若干写法，`___` 表示任意填空内容；某个关卡里有题目的
///   题面或正确选项包含其中一种写法即算映射（忽略大小写与标点）。
class CoverageReport {
  const CoverageReport({
    required this.unit,
    required this.uncoveredWords,
    required this.uncoveredSentences,
  });

  final String unit;
  final List<String> uncoveredWords;
  final List<String> uncoveredSentences;

  bool get isComplete => uncoveredWords.isEmpty && uncoveredSentences.isEmpty;

  @override
  String toString() => isComplete
      ? '$unit：词汇与句型全部覆盖'
      : '$unit 未覆盖：词汇 $uncoveredWords；句型 $uncoveredSentences';
}

class CoverageAudit {
  const CoverageAudit({this.loader = const UnitLoader()});

  final UnitLoader loader;

  /// 审计一个单元数据文件（assets/data/unitN.json 的内容）。
  CoverageReport run(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    final sentences = (json['sentences'] as List? ?? const []).cast<String>();
    return audit(loader.parse(source), sentences);
  }

  CoverageReport audit(Unit unit, List<String> sentences) {
    final questions = [for (final l in unit.levels) ...l.questions];
    final ids = {for (final q in questions) q.id};
    final texts = [
      for (final q in questions) ...[
        _normalize(q.prompt),
        _normalize(q.options[q.answer]),
      ],
    ];

    final uncoveredWords = [
      for (final w in unit.words)
        if (!ids.contains('w-${w.en}') && !ids.contains('wz-${w.en}')) w.en,
    ];
    final uncoveredSentences = [
      for (final s in sentences)
        if (!_variants(s).any((re) => texts.any(re.hasMatch))) s,
    ];
    return CoverageReport(
      unit: unit.code,
      uncoveredWords: uncoveredWords,
      uncoveredSentences: uncoveredSentences,
    );
  }

  /// 语法映射审计（EN-T-017）：每条语法小讲解映射的句型，都要出现在本单元某个关卡的
  /// 题面或正确选项里；返回未映射到关卡的句型（未映射即缺陷）。
  List<String> uncoveredGrammarPatterns(Unit unit, List<GrammarNote> notes) {
    final texts = [
      for (final l in unit.levels)
        for (final q in l.questions) ...[
          _normalize(q.prompt),
          _normalize(q.options[q.answer]),
        ],
    ];
    return [
      for (final n in notes)
        for (final p in n.patterns)
          if (!_variants(p).any((re) => texts.any(re.hasMatch))) p,
    ];
  }

  /// 听力映射审计（EN-T-017）：句型的某种写法要在听选题的朗读音频（stem.audio）里出现；
  /// 返回没有任何听选题朗读的句型。
  List<String> uncoveredListeningSentences(
    List<String> sentences,
    Iterable<String> listenBankSources,
  ) {
    final heard = <String>[
      for (final source in listenBankSources)
        for (final raw
            in ((jsonDecode(source) as Map<String, dynamic>)['questions']
                    as List? ??
                const []))
          if (raw is Map &&
              raw['stem'] is Map &&
              (raw['stem'] as Map)['audio'] is String)
            _normalize((raw['stem'] as Map)['audio'] as String),
    ];
    return [
      for (final s in sentences)
        if (!_heard(s, heard)) s,
    ];
  }

  /// 口语映射审计（EN-T-017）：逐词跟读需要示范音，返回在音频索引里找不到示范音的单词
  /// （索引键忽略大小写与标点）。
  List<String> wordsWithoutModelAudio(
    List<String> words,
    Iterable<String> audioIndexKeys,
  ) {
    final have = {for (final k in audioIndexKeys) _normalize(k)};
    return [
      for (final w in words)
        if (!have.contains(_normalize(w))) w,
    ];
  }

  /// 整句匹配；复合句型（如 `Hi, ___. I'm ___.`）没有整句音频时，按分句逐个匹配。
  static bool _heard(String pattern, List<String> heard) {
    if (_variants(pattern).any((re) => heard.any(re.hasMatch))) return true;
    final parts = pattern
        .split(RegExp(r'[,.!?]'))
        .where((p) => _normalize(p).replaceAll('___', '').trim().isNotEmpty)
        .toList();
    return parts.length > 1 &&
        parts.every((p) => _variants(p).any((re) => heard.any(re.hasMatch)));
  }

  static List<RegExp> _variants(String pattern) => [
    for (final v in pattern.split('/'))
      if (_normalize(v).isNotEmpty)
        RegExp(
          '\\b${_normalize(v).split('___').map((p) => RegExp.escape(p.trim())).join(r'\s*.+?\s*')}\\b',
        ),
  ];

  static String _normalize(String text) => text
      .toLowerCase()
      .replaceAll('’', "'")
      .replaceAll(RegExp(r'[.,!?;:]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
