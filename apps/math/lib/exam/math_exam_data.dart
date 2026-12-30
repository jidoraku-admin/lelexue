// 数学考试数据适配（MA-201，决定 0096）：题库 → 共通 ExamQuestion；考试规则读 exam-spec。
// 换册换版本只换数据：spec 路径、题库文件由目录数据决定，这里不写死课本内容。
import 'dart:convert';

import 'package:shared/exam.dart';

/// 开放单元测试的单元（MA-202：第 1–7 单元）。
const Set<int> mathExamUnits = {1, 2, 3, 4, 5, 6, 7};

/// 期中、期末样板（本册考试数据齐全的单元都参加；spec 的 midtermUnitIds 决定期中范围）。
const bool mathMidFinalEnabled = true;

const String mathExamSpecPath = 'assets/pep/g3a/data/exam/math-g3a-exam-spec.json';

/// 单元考试专用题文件（可没有）。
String mathExamItemsPath(int unitNo) =>
    'assets/pep/g3a/data/exam/math-g3-unit${unitNo.toString().padLeft(2, '0')}-exam-items.json';

/// 把题库 JSON（question-model v1，items 数组）转成考题。只取能自动判分的选择题（answer.kind=choice）。
/// 题坏了（缺选项、答案下标越界）跳过，不抛异常。
List<ExamQuestion> parseMathExamItems(String json) {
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
  if (answer is! Map || answer['kind'] != 'choice' || answer['index'] is! int) return null;
  if (options is! List || options.length < 2 || stem is! Map || stem['text'] is! String) return null;
  if (kps is! List || kps.isEmpty || kps.first is! String) return null;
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
    unitId: item['unit'] as String,
    kind: 'choice',
    prompt: stem['text'] as String,
    options: texts,
    answers: [texts[idx]],
    explanation: explanation is Map && explanation['text'] is String ? explanation['text'] as String : '',
    examPool: params is Map && params['examPool'] == true ? true : null,
  );
}

/// 单元 [unitNo] 的考题库：平时练习题库 + 考试专用题。读不到的文件跳过。
/// 只收考试规则里列出的知识点的题：缺口点、待核点（题已备好但学页未上）不进正式卷。
Future<List<ExamQuestion>> loadMathExamBank(
  Iterable<int> unitNos,
  Future<String> Function(String dataFile) read,
  String? Function(int unitNo) practiceFileOf,
) async {
  final out = <ExamQuestion>[];
  final inSpec = {
    for (final u in parseExamSpec(await read(mathExamSpecPath)).units)
      for (final p in u.points) p.kpId,
  };
  for (final n in unitNos) {
    final files = [practiceFileOf(n), mathExamItemsPath(n)];
    for (final f in files) {
      if (f == null) continue;
      try {
        out.addAll(parseMathExamItems(await read(f)).where((q) => inSpec.contains(q.kpId)));
      } catch (_) {
        // 该单元没有这类数据时跳过。
      }
    }
  }
  return out;
}

Future<ExamSpec> loadMathExamSpec(Future<String> Function(String dataFile) read) async =>
    parseExamSpec(await read(mathExamSpecPath));
