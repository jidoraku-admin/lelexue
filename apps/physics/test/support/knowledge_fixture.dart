// 测试用：从 assets/data/knowledge-points.json 读取知识点表（PH-IN-23）。
import 'dart:io';

import 'package:lelexue_physics/data/knowledge_points.dart';

final KnowledgePointTable knowledgeTable =
    KnowledgePointTable.parse(File(knowledgePointsAsset).readAsStringSync());

/// 某单元（如 ch02）的知识点 id → 名称。
Map<String, String> kpNames(String unit) => knowledgeTable.namesOf(unit);
