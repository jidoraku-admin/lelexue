// 英语考试数据适配（EN-T-760，决定 0096）：题库 → 共通 ExamQuestion；考试规则读 exam-spec。
// 换册换版本只换数据：spec 与题文件路径集中在这里，不写死课本内容。
import 'dart:convert';

import 'package:shared/exam.dart';

const String englishExamSpecPath = 'assets/data/exam/english-pep-g3a-exam-spec.json';

/// 单元考试专用题文件（可没有）。
String englishExamItemsPath(int unitNo) =>
    'assets/data/exam/en-pep-g3a-unit${unitNo.toString().padLeft(2, '0')}-exam-items.json';

/// 单元听音题文件（听录音选词，题干配播放键；可没有）。
String englishExamListeningPath(int unitNo) =>
    'assets/data/exam/en-pep-g3a-unit${unitNo.toString().padLeft(2, '0')}-exam-listening-items.json';

/// 单元代码（unit1）→ 考试规则里的单元号（u01）。认不出返回 null。
String? englishExamUnitId(String unitCode) {
  final m = RegExp(r'(\d+)$').firstMatch(unitCode);
  if (m == null) return null;
  return 'u${int.parse(m.group(1)!).toString().padLeft(2, '0')}';
}

/// 课编号（u1-b）→（单元号, 课号）；认不出返回 null。a→1、b→2、c→3。
({int unit, int lesson})? englishExamLessonOf(String lessonId) {
  final m = RegExp(r'^u(\d+)-([a-z])$').firstMatch(lessonId);
  if (m == null) return null;
  return (unit: int.parse(m.group(1)!), lesson: m.group(2)!.codeUnitAt(0) - 0x60);
}

/// 把题库 JSON（question-model v1，items 数组）转成考题。
/// 只取能自动判分的选择题（answer.kind=choice）；听音题带 params.audioLabel，由整场流程的 figureBuilder 画播放键。题坏了（缺选项、答案下标越界）跳过，不抛异常。
List<ExamQuestion> parseEnglishExamItems(String json) {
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
  final params = item['params'];
  if (item['id'] is! String || item['unit'] is! String) return null;
  if (item['itemType'] == 'english.exam_listen_choice' && !(params is Map && params['audioLabel'] is String)) return null;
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

/// 单元 [unitNos] 的考题库。读不到的文件跳过；只收考试规则里列出的知识点的题。
Future<List<ExamQuestion>> loadEnglishExamBank(
  Iterable<int> unitNos,
  Future<String> Function(String dataFile) read,
) async {
  final inSpec = {
    for (final u in parseExamSpec(await read(englishExamSpecPath)).units)
      for (final p in u.points) p.kpId,
  };
  final out = <ExamQuestion>[];
  for (final n in unitNos) {
    try {
      out.addAll(parseEnglishExamItems(await read(englishExamItemsPath(n))).where((q) => inSpec.contains(q.kpId)));
    } catch (_) {
      // 该单元没有考试题文件时跳过。
    }
    try {
      out.addAll(parseEnglishExamItems(await read(englishExamListeningPath(n))).where((q) => inSpec.contains(q.kpId)));
    } catch (_) {
      // 该单元没有听音题文件时跳过。
    }
  }
  return out;
}

Future<ExamSpec> loadEnglishExamSpec(Future<String> Function(String dataFile) read) async =>
    parseExamSpec(await read(englishExamSpecPath));
