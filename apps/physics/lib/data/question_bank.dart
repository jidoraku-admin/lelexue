// 第一章题库文件（S-13 契约 v1）的加载与判题（PH-110-d，决定 0024 第 3 条）。
//
// 文件格式：{"bank": "...", "items": [S-13 题目...]}。
// 判题沿用 core/ 下的纯 Dart 规则：刻度尺读数、平均速度、匀速/变速分类。
import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import '../core/readings.dart' show isCorrectRulerLength;
import '../core/speed_answer.dart';
import '../core/uniform_motion.dart';
import 'choice_level.dart' show LevelFormatException;
import 'option_shuffle.dart';

/// 一道 S-13 题目（只保留物理判题与展示需要的字段）。
class BankItem {
  const BankItem({
    required this.id,
    required this.itemType,
    required this.stem,
    required this.explanation,
    required this.answerKind,
    required this.params,
    this.knowledgePoint = '',
    this.options = const [],
    this.accepted = const [],
    this.correctIndex,
  });

  final String id;
  final String itemType;
  final String stem;
  final String explanation;
  final String answerKind; // 'text' 或 'choice'
  final Map<String, dynamic> params;
  final String knowledgePoint;
  final List<String> options;
  final List<String> accepted;
  final int? correctIndex;

  /// 选择题判题。
  bool judgeChoice(int chosen) {
    if (answerKind != 'choice') {
      throw StateError('$id 不是选择题');
    }
    return chosen == correctIndex;
  }

  /// 文字作答题判题：刻度尺读数与平均速度。
  bool judgeText(String input) {
    if (answerKind != 'text') {
      throw StateError('$id 不是文字作答题');
    }
    switch (itemType) {
      case 'physics.ruler_read':
        final m = RegExp(r'^\s*([+-]?\d+(?:\.\d+)?)\s*(?:cm|厘米)?\s*$')
            .firstMatch(input);
        if (m == null) return false;
        final trueCm = _num('endCm') - _num('startCm');
        return isCorrectRulerLength(double.parse(m.group(1)!), trueCm);
      case 'physics.speed_value':
        return judgeSpeedAnswer(input, _num('distanceM') / _num('timeS')) ==
            SpeedJudgement.correct;
    }
    throw StateError('$id 的题型 $itemType 不支持文字判题');
  }

  /// P3 题：由路程数据算出的标准答案（选项下标：0 匀速，1 变速）。
  int? get computedMotionIndex {
    if (itemType != 'physics.motion_classify') return null;
    final data = (params['cumulativeM'] as List)
        .map((e) => (e as num).toDouble())
        .toList();
    return classifyMotion(data) == MotionKind.uniform ? 0 : 1;
  }

  double _num(String key) => (params[key] as num).toDouble();
}

/// 一个题库文件。
class QuestionBank {
  const QuestionBank(this.id, this.items, {this.texts = const {}});

  final String id;

  /// 本关文案（灯灯鼓励、反馈等），来自题库文件的 `texts`，可为空。
  final Map<String, String> texts;
  final List<BankItem> items;
}

class QuestionBankLoader {
  const QuestionBankLoader();

  QuestionBank parse(String source) {
    final root = _obj(jsonDecode(source), '题库文件');
    final id = _str(root['bank'], 'bank');
    final raw = root['items'];
    if (raw is! List || raw.isEmpty) {
      throw LevelFormatException('items 必须是非空列表');
    }
    final ids = <String>{};
    final items = <BankItem>[];
    for (var i = 0; i < raw.length; i++) {
      final where = 'items[$i]';
      final m = _obj(raw[i], where);
      final itemId = _str(m['id'], '$where.id');
      if (!ids.add(itemId)) {
        throw LevelFormatException('$where.id 重复：$itemId');
      }
      final answer = _obj(m['answer'], '$where.answer');
      final kind = _str(answer['kind'], '$where.answer.kind');
      final options = <String>[];
      final list = m['options'];
      if (list != null) {
        if (list is! List) throw LevelFormatException('$where.options 必须是列表');
        for (var j = 0; j < list.length; j++) {
          final o = _obj(list[j], '$where.options[$j]');
          options.add(_str(o['text'], '$where.options[$j].text'));
        }
      }
      int? index;
      var accepted = <String>[];
      if (kind == 'choice') {
        final v = answer['index'];
        if (v is! int || v < 0 || v >= options.length) {
          throw LevelFormatException('$where.answer.index 超出选项范围');
        }
        index = v;
      } else if (kind == 'text') {
        final a = answer['accepted'];
        if (a is! List || a.isEmpty) {
          throw LevelFormatException('$where.answer.accepted 必须是非空列表');
        }
        accepted = a.cast<String>();
      } else {
        throw LevelFormatException('$where.answer.kind 不支持：$kind');
      }
      final params = m['params'];
      final stem = _obj(m['stem'], '$where.stem');
      final explanation = _obj(m['explanation'], '$where.explanation');
      final computed = _computedMotionIndex(m, kind);
      if (computed != null && computed != index) {
        throw LevelFormatException('$where 的答案与路程数据算出的结果不一致');
      }
      if (kind == 'choice') {
        final sh = shuffleOptions(itemId, options, index!);
        options
          ..clear()
          ..addAll(sh.options);
        index = sh.answer;
      }
      final item = BankItem(
        id: itemId,
        itemType: _str(m['itemType'], '$where.itemType'),
        stem: _str(stem['text'], '$where.stem.text'),
        explanation: _str(explanation['text'], '$where.explanation.text'),
        answerKind: kind,
        params: params is Map<String, dynamic> ? params : const {},
        knowledgePoint: _firstKnowledgePoint(m['knowledgePoints']),
        options: options,
        accepted: accepted,
        correctIndex: index,
      );
      items.add(item);
    }
    final rawTexts = root['texts'];
    final texts = <String, String>{};
    if (rawTexts != null) {
      for (final e in _obj(rawTexts, 'texts').entries) {
        texts[e.key] = _str(e.value, 'texts.${e.key}');
      }
    }
    return QuestionBank(id, items, texts: texts);
  }

  /// 洗牌前按路程数据算出的匀速/变速答案下标（仅 motion_classify 题）。
  int? _computedMotionIndex(Map<String, dynamic> m, String kind) {
    if (kind != 'choice' || m['itemType'] != 'physics.motion_classify') {
      return null;
    }
    final p = m['params'];
    if (p is! Map<String, dynamic> || p['cumulativeM'] is! List) return null;
    final data = (p['cumulativeM'] as List)
        .map((e) => (e as num).toDouble())
        .toList();
    return classifyMotion(data) == MotionKind.uniform ? 0 : 1;
  }

  String _firstKnowledgePoint(Object? v) =>
      v is List && v.isNotEmpty && v.first is String ? v.first as String : '';

  Map<String, dynamic> _obj(Object? v, String where) =>
      v is Map<String, dynamic>
      ? v
      : throw LevelFormatException('$where 必须是对象');

  String _str(Object? v, String where) => v is String && v.isNotEmpty
      ? v
      : throw LevelFormatException('$where 必须是非空文字');
}

/// 从资源包读取题库文件。
class QuestionBankRepository {
  const QuestionBankRepository(
    this.bundle, {
    this.loader = const QuestionBankLoader(),
  });

  final AssetBundle bundle;
  final QuestionBankLoader loader;

  Future<QuestionBank> load(String asset) async =>
      loader.parse(await bundle.loadString(asset, cache: false));
}
