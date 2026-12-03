/// 英语知识点模型。知识点清单不写在代码里，随单元数据文件（assets/data/unitN.json 的 knowledgePoints）读取。
/// Unit 1 清单与 docs/data/english-g3a-knowledge-points.json 一致（#95）；
/// Unit 2、Unit 3 清单为草稿（#190），单元 validation 为 not_checked，核对完成前不得发布。
library;

class KnowledgePoint {
  const KnowledgePoint({
    required this.id,
    required this.name,
    required this.pattern,
  });

  final String id;
  final String name;
  final String pattern;

  factory KnowledgePoint.fromJson(Map<String, dynamic> json) => KnowledgePoint(
    id: json['id'] as String,
    name: json['name'] as String,
    pattern: json['pattern'] as String,
  );
}
