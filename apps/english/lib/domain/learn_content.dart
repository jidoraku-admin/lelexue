/// 讲解卡内容按单元取用（WBS 25.1，EN-T-208；EN-T-288 改读 PEP 单元数据）。
///
/// 词汇卡、句型卡、语法小讲解与错因库全部读 assets/data/<版本>/cards/unitN.json，不写死课本内容。
library;

import 'dart:convert';

import 'package:flutter/services.dart';

import '../data/english_assets.dart';
import '../data/english_edition.dart';
import 'error_explanation.dart';
import 'grammar_note.dart';
import 'sentence_card.dart';
import 'unit.dart';
import 'vocab_card.dart';

class LearnContent {
  const LearnContent({
    required this.vocab,
    required this.sentences,
    required this.grammar,
    required this.errorBank,
  });

  final List<VocabCard> vocab;
  final List<SentenceCard> sentences;
  final List<GrammarNote> grammar;
  final ErrorExplanationBank errorBank;
}

/// 已读入的讲解内容，键为规范化后的单元代码。
final Map<String, LearnContent> _loaded = {};

String _unitKey(String unitCode) => unitCode.replaceAll(' ', '').toLowerCase();

/// 讲解卡数据文件路径：assets/data/版本目录/cards/unitN.json；单元代码格式不对返回 null。
String? learnCardsAsset(String unitCode) {
  final m = RegExp(r'^unit(\d+)$').firstMatch(_unitKey(unitCode));
  if (m == null) return null;
  return '${englishEditionBase('assets/data')}/cards/unit${m.group(1)}.json';
}

/// 解析讲解卡数据：词汇卡、句型卡、语法小讲解、错因库全部来自数据文件。
LearnContent parseLearnContent(String source) {
  final root = jsonDecode(source) as Map<String, dynamic>;
  List<Map<String, dynamic>> list(String k) => [
    for (final e in (root[k] as List? ?? const [])) e as Map<String, dynamic>,
  ];
  final errors = <ErrorKind, ErrorExplanation>{};
  final rawErr = (root['errors'] as Map?)?.cast<String, dynamic>() ?? const {};
  for (final kind in ErrorKind.values) {
    final e = rawErr[kind.name] as Map<String, dynamic>?;
    if (e == null) continue;
    errors[kind] = ErrorExplanation(
      kind: kind,
      rule: e['rule'] as String,
      correctUsage: e['correctUsage'] as String,
      whyWrong: e['whyWrong'] as String,
    );
  }
  return LearnContent(
    vocab: [
      for (final v in list('vocab'))
        VocabCard(
          en: v['en'] as String,
          zh: v['zh'] as String,
          example: v['example'] as String,
          imageAsset: v['imageAsset'] as String,
          audioAsset: v['audioAsset'] as String,
          slowAudioAsset: v['slowAudioAsset'] as String,
        ),
    ],
    sentences: [
      for (final s in list('sentences'))
        SentenceCard(
          pattern: s['pattern'] as String,
          usage: s['usage'] as String,
          examples: (s['examples'] as List).cast<String>(),
        ),
    ],
    grammar: [
      for (final g in list('grammar'))
        GrammarNote(
          id: g['id'] as String,
          point: g['point'] as String,
          explanation: g['explanation'] as String,
          patterns: (g['patterns'] as List).cast<String>(),
        ),
    ],
    errorBank: ErrorExplanationBank(errors),
  );
}

/// 读入单元的讲解内容并缓存；没有数据文件时返回 null。界面进入单元时先调用，之后可同步取用。
Future<LearnContent?> loadLearnContent(
  String unitCode, {
  AssetBundle? bundle,
}) async {
  final cached = _loaded[_unitKey(unitCode)];
  if (cached != null) return cached;
  final asset = learnCardsAsset(unitCode);
  if (asset == null) return null;
  try {
    final raw = await (bundle ?? englishBundle).loadString(asset);
    return _loaded[_unitKey(unitCode)] = parseLearnContent(raw);
  } catch (_) {
    return null;
  }
}

/// 取已读入的单元讲解内容；未读入或没有时返回 null（界面不显示入口）。
LearnContent? learnContentForUnit(String unitCode) =>
    _loaded[_unitKey(unitCode)];

/// 已读入的所有讲解卡中，[match] 命中的词的配图资源路径；没有返回 null。
String? learnIllustrationWhere(bool Function(String en) match) {
  for (final c in _loaded.values) {
    for (final v in c.vocab) {
      if (match(v.en)) return v.imageAsset;
    }
  }
  return null;
}

/// 测试用：清空缓存。
void resetLearnContentCache() => _loaded.clear();

/// 按关卡阶段选错误类型：认词关错在选词，句型与运用关错在句子结构。
ErrorKind errorKindForStage(Stage stage) {
  switch (stage) {
    case Stage.word:
      return ErrorKind.wordChoice;
    case Stage.sentence:
    case Stage.use:
      return ErrorKind.grammar;
    default:
      return ErrorKind.other;
  }
}
