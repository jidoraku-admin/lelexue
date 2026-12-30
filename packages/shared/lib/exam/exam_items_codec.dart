// 考题文件解析（五科共用，question-model v1：items 数组）。
// 各科只提供文件路径和 spec；题文件格式、转换规则在这里统一，换册换版本只换数据。
import 'dart:convert';

import 'exam_models.dart';

/// 把题库 JSON 转成考题。只取能自动判分的单选题（answer.kind=choice）。
/// 题坏了（缺选项、答案下标越界、缺知识点）跳过，不抛异常。
List<ExamQuestion> parseExamItems(String json) {
  final Object? root;
  try {
    root = jsonDecode(json);
  } on FormatException {
    return const [];
  }
  if (root is! Map || root['items'] is! List) return const [];
  final out = <ExamQuestion>[];
  for (final raw in root['items'] as List) {
    if (raw is! Map) continue;
    final q = _toQuestion(raw);
    if (q != null) out.add(q);
  }
  return out;
}

ExamQuestion? _toQuestion(Map item) {
  final answer = item['answer'];
  final options = item['options'];
  final stem = item['stem'];
  final kps = item['knowledgePoints'];
  if (item['id'] is! String || item['unit'] is! String) return null;
  if (answer is! Map || answer['kind'] != 'choice' || answer['index'] is! int) return null;
  if (options is! List || options.length < 2 || stem is! Map || stem['text'] is! String) return null;
  if (kps is! List || kps.isEmpty || kps.any((k) => k is! String)) return null;
  final idx = answer['index'] as int;
  if (idx < 0 || idx >= options.length) return null;
  final texts = [
    for (final o in options)
      if (o is Map && o['text'] is String) o['text'] as String,
  ];
  if (texts.length != options.length) return null;
  final params = item['params'];
  final explanation = item['explanation'];
  return ExamQuestion(
    id: item['id'] as String,
    kpId: kps.first as String,
    extraKpIds: [for (final k in kps.skip(1)) k as String],
    unitId: item['unit'] as String,
    kind: 'choice',
    prompt: stem['text'] as String,
    options: texts,
    answers: [texts[idx]],
    explanation: explanation is Map && explanation['text'] is String ? explanation['text'] as String : '',
    examPool: params is Map && params['examPool'] == true ? true : null,
    params: params is Map ? {for (final e in params.entries) e.key.toString(): e.value} : const {},
  );
}

/// 读一批题文件合成题库；读不到或解析不了的文件跳过。
Future<List<ExamQuestion>> loadExamBank(Iterable<String> files, Future<String> Function(String file) read) async {
  final out = <ExamQuestion>[];
  final seen = <String>{};
  for (final f in files) {
    try {
      for (final q in parseExamItems(await read(f))) {
        if (seen.add(q.id)) out.add(q);
      }
    } catch (_) {
      // 该文件不存在时跳过（例如某单元没有考试专用题）。
    }
  }
  return out;
}
