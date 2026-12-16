import 'knowledge_points.dart';
import 'level_run.dart';

/// 「本次学会了」小结（EN-T-244，设计 §A3）：
/// 取本关首次即答对的题所属知识点，按出现顺序去重，返回知识点名称。
/// 只正向列出学会的内容，不列没答对的。
List<String> learnedPointNames(
  List<FirstAnswer> answers,
  List<KnowledgePoint> points,
) {
  final names = <String>[];
  for (final a in answers) {
    if (!a.correct) continue;
    final id = a.question.knowledgePointId;
    if (id == null) continue;
    final name = points.where((k) => k.id == id).firstOrNull?.name;
    if (name != null && !names.contains(name)) names.add(name);
  }
  return names;
}
