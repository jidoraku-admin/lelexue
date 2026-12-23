// R11 书院考场的纯逻辑（PH-IN-39，依 round2/briefs/r11-exam-hall.md）。无界面依赖，原创。
import '../../data/option_shuffle.dart';

class ExamQuestion {
  const ExamQuestion({
    required this.prompt,
    required this.pointId,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  final String prompt;
  final String pointId;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  bool judge(int chosen) => chosen == correctIndex;
}

class ExamResult {
  const ExamResult({
    required this.hits,
    required this.total,
    required this.passDamage,
  });

  /// 答对题数（即「出招」次数）。
  final int hits;
  final int total;
  final int passDamage;

  bool get passed => hits >= passDamage;
}

ExamResult judgeExam(List<bool> answers, {required int passDamage}) =>
    ExamResult(
      hits: answers.where((a) => a).length,
      total: answers.length,
      passDamage: passDamage,
    );

/// 错题所在知识点（去重，按首次出错顺序）。
List<String> weakPoints(List<ExamQuestion> qs, List<bool> answers) {
  final out = <String>[];
  for (var i = 0; i < answers.length && i < qs.length; i++) {
    if (!answers[i] && !out.contains(qs[i].pointId)) out.add(qs[i].pointId);
  }
  return out;
}

const examTextKeys = [
  'title',
  'progress',
  'hit',
  'miss',
  'next',
  'result',
  'passed',
  'retry',
  'weakTitle',
  'weakItem',
  'review',
  'close',
  'loadError',
];

class ExamChapter {
  const ExamChapter({
    required this.chapter,
    required this.examiner,
    required this.realmName,
    required this.bossBank,
    required this.reviewBank,
    required this.hp,
    required this.passDamage,
  });

  final int chapter;
  final String examiner, realmName, bossBank, reviewBank;
  final int hp, passDamage;
}

class ExamData {
  const ExamData({required this.texts, required this.chapters});
  final Map<String, String> texts;
  final List<ExamChapter> chapters;

  ExamChapter chapter(int n) => chapters.firstWhere(
    (c) => c.chapter == n,
    orElse: () => throw FormatException('exam_hall：没有第 $n 章'),
  );

  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }
}

/// 从题库 JSON（items 为 physics.choice）取前 [count] 道正式题（跳过备用题）。
List<ExamQuestion> parseExamQuestions(Object? root, int count) {
  final items = root is Map ? root['items'] : null;
  if (items is! List) throw const FormatException('exam_hall：题库缺少 items');
  final out = <ExamQuestion>[];
  for (final it in items) {
    if (out.length >= count) break;
    if (it is! Map) continue;
    final params = it['params'];
    if (params is Map && params['role'] == 'reserve') continue;
    // 选项排布（PH-IN-62）：按题 id 固定种子洗牌并重映射答案下标。
    final sh = shuffleOptions('${it['id'] ?? (it['stem'] as Map)['text']}', [
      for (final o in it['options'] as List) (o as Map)['text'] as String,
    ], (it['answer'] as Map)['index'] as int);
    out.add(
      ExamQuestion(
        prompt: (it['stem'] as Map)['text'] as String,
        pointId: (it['knowledgePoints'] as List).first as String,
        options: sh.options,
        correctIndex: sh.answer,
        explanation: (it['explanation'] as Map)['text'] as String,
      ),
    );
  }
  if (out.length < count) {
    throw FormatException('exam_hall：正式题不足 $count 道');
  }
  return out;
}

/// 知识点 id 末尾 kNNN → 第 N 式。
int pointOrdinal(String pointId) =>
    int.tryParse(RegExp(r'k0*(\d+)$').firstMatch(pointId)?.group(1) ?? '') ?? 0;
