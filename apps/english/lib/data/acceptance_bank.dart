import 'dart:convert';

import '../domain/option_shuffle.dart';

import 'english_assets.dart';

import '../domain/unit.dart';

/// 验收卷题库（总监 2026-12-13 中事 A2）：按单元号读取
/// assets/data/question_bank/`unit<N>_choose.json`，转成带知识点的 [Question]。
/// 新增单元只需新增题库文件，这里不需要改动。
class AcceptanceBankRepository {
  const AcceptanceBankRepository();

  /// 单元数据路径（如 assets/data/unit2.json）对应的题库路径。
  static String bankPathFor(String unitAssetPath) {
    final slash = unitAssetPath.lastIndexOf('/');
    final dir = slash < 0 ? '' : unitAssetPath.substring(0, slash + 1);
    final name = unitAssetPath.substring(slash + 1).replaceAll('.json', '');
    return '${dir}question_bank/${name}_choose.json';
  }

  /// 读取题库；文件缺失或格式不对时返回空列表，验收退回用关卡题，不报错。
  Future<List<Question>> load(String unitAssetPath) async {
    try {
      final source = await englishBundle.loadString(bankPathFor(unitAssetPath));
      return parseAcceptanceBank(source);
    } catch (_) {
      return const [];
    }
  }
}

/// 解析选择题题库。只取有知识点、题干、文字选项与合法答案下标的题，其余跳过。
List<Question> parseAcceptanceBank(String source) {
  final root = jsonDecode(source);
  if (root is! Map<String, dynamic>) return const [];
  final bankSalt = (root['shuffleSalt'] as int?) ?? 0;
  final result = <Question>[];
  for (final raw in (root['questions'] as List? ?? const [])) {
    if (raw is! Map<String, dynamic>) continue;
    final id = raw['id'];
    final kps = raw['knowledgePoints'];
    final stem = raw['stem'];
    final answer = raw['answer'];
    final options = raw['options'];
    if (id is! String || kps is! List || kps.isEmpty || kps.first is! String) {
      continue;
    }
    if (stem is! Map || answer is! Map || options is! List) continue;
    final text = stem['text'];
    final index = answer['index'];
    final texts = [
      for (final o in options)
        if (o is Map && o['text'] is String) o['text'] as String,
    ];
    if (text is! String || text.isEmpty || index is! int) continue;
    if (texts.length != options.length || index < 0 || index >= texts.length) {
      continue;
    }
    final sh = shuffleOptions(id, texts, index, salt: bankSalt);
    result.add(
      Question(
        id: id,
        prompt: text,
        options: sh.options,
        answer: sh.answerIndex,
        explanation: ((raw['explanation'] as Map?)?['text'] as String?) ?? '',
        knowledgePointId: kps.first as String,
        knowledgePointIdsV1: [
          for (final k in (raw['knowledgePointsV1'] as List? ?? const []))
            if (k is String) k,
        ],
      ),
    );
  }
  return result;
}
