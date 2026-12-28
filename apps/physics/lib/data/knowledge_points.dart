// 知识点表（PH-IN-23，D1～D3、F2；按共通 S-54-a 契约，知识点是数据，不写死在代码里）。
//
// 文件 assets/data/knowledge-points.json：每个知识点有 id、所属单元（unit，对应目录里的单元码）、
// 名称（复习卡标题）、可选 bossPoint（Boss 考点编码，如 s1、p1；没有则不是 Boss 考点）。
// 换版本、换册只换这份数据，不改 .dart。
import 'dart:convert';

import 'package:flutter/services.dart';

import '../core/physics_assets.dart';
import 'choice_level.dart' show LevelFormatException;

/// 知识点表文件。
String get knowledgePointsAsset => physicsData('knowledge-points.json');

class KnowledgePoint {
  const KnowledgePoint({
    required this.id,
    required this.unit,
    required this.name,
    this.bossPoint,
  });

  final String id;
  final String unit;
  final String name;

  /// Boss 考点编码；null 表示不是 Boss 考点。
  final String? bossPoint;
}

class KnowledgePointTable {
  KnowledgePointTable(Iterable<KnowledgePoint> points)
    : points = List.unmodifiable(points) {
    final seen = <String>{};
    for (final p in this.points) {
      if (!seen.add(p.id)) throw LevelFormatException('知识点重复：${p.id}');
    }
  }

  factory KnowledgePointTable.parse(String text) {
    final root = jsonDecode(text);
    final list = root is Map<String, dynamic> ? root['knowledgePoints'] : null;
    if (list is! List) throw LevelFormatException('知识点表缺少 knowledgePoints');
    return KnowledgePointTable([
      for (final e in list)
        if (e is Map<String, dynamic>)
          KnowledgePoint(
            id: _text(e, 'id'),
            unit: _text(e, 'unit'),
            name: _text(e, 'name'),
            bossPoint: e['bossPoint'] as String?,
          )
        else
          throw LevelFormatException('知识点表条目格式错误'),
    ]);
  }

  static String _text(Map<String, dynamic> e, String key) {
    final v = e[key];
    if (v is! String || v.isEmpty) {
      throw LevelFormatException('知识点缺少 $key：$e');
    }
    return v;
  }

  final List<KnowledgePoint> points;

  /// 某单元的知识点 id → 名称，按表中顺序。
  Map<String, String> namesOf(String unit) => {
    for (final p in points)
      if (p.unit == unit) p.id: p.name,
  };

  /// 知识点 id 对应的 Boss 考点编码；不存在或不是 Boss 考点时返回 null。
  String? bossPointOf(String knowledgePointId) {
    for (final p in points) {
      if (p.id == knowledgePointId) return p.bossPoint;
    }
    return null;
  }

  /// 知识点 id 属于某单元且是 Boss 考点时，按枚举取值；否则抛出 [LevelFormatException]。
  T bossPoint<T extends Enum>({
    required String itemId,
    required String knowledgePointId,
    required String unit,
    required List<T> values,
  }) {
    final code = points
        .where((p) => p.id == knowledgePointId && p.unit == unit)
        .map((p) => p.bossPoint)
        .firstOrNull;
    if (code == null) {
      throw LevelFormatException('$itemId 的知识点不属于单元 $unit：$knowledgePointId');
    }
    for (final v in values) {
      if (v.name == code) return v;
    }
    throw LevelFormatException('$itemId 的 Boss 考点未登记：$code');
  }
}

class KnowledgePointRepository {
  const KnowledgePointRepository(this.bundle);

  final AssetBundle bundle;

  Future<KnowledgePointTable> load() async => KnowledgePointTable.parse(
    await bundle.loadString(
      await resolvePhysicsKey(bundle, knowledgePointsAsset),
      cache: false,
    ),
  );
}
