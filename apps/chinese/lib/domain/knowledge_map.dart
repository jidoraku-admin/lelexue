/// 逐题知识点映射（CH-60-c）：由 `assets/<版本>/<册>/chinese-knowledge-points.json`
/// （tool/gen_kp_map.py 生成）给出「单元·步骤·题目 id → 知识点编号」。
/// 键 `*` 表示该步骤整体归一个知识点。查不到时退回「单元·步骤」兜底编号（k900 起），
/// 保证作答不丢，且编号仍符合 chinese.g<年级>.v<册>.u<单元>.k<序号>。
library;

class ChineseKnowledgeMap {
  const ChineseKnowledgeMap(this._units);

  /// 空映射：所有作答走兜底编号。
  const ChineseKnowledgeMap.empty() : _units = const {};

  final Map<String, Map<String, Map<String, String>>> _units;

  factory ChineseKnowledgeMap.fromJson(Map<String, dynamic> j) {
    final units = <String, Map<String, Map<String, String>>>{};
    for (final u in (j['units'] as Map<String, dynamic>).entries) {
      units[u.key] = {
        for (final s in (u.value as Map<String, dynamic>).entries)
          s.key: (s.value as Map<String, dynamic>).cast<String, String>(),
      };
    }
    return ChineseKnowledgeMap(units);
  }

  static const List<String> _stepOrder = [
    'match',
    'radical',
    'wordchain',
    'sentence',
    'falling',
    'transfer',
    'reading',
    'spot',
    'dictation',
    'link',
  ];

  String _fallback(int unit, String step) {
    final i = _stepOrder.indexOf(step);
    return 'chinese.g3.v1.u${unit.toString().padLeft(2, '0')}.k${900 + (i < 0 ? 99 : i)}';
  }

  /// 题目 [itemId] 所属知识点。
  String kpFor(int unit, String step, String itemId) {
    final m = _units['$unit']?[step];
    return m?[itemId] ?? m?['*'] ?? _fallback(unit, step);
  }

  /// CH-182 ⑤：该步骤的知识点是单元级共用的（只有 `*` 通配）。
  /// 共用时星级不分课，课卡须另按本课完成记录判断，否则一课练完全单元的课都变「进行中」。
  bool isUnitWide(int unit, String step) {
    final m = _units['$unit']?[step];
    return m != null && m.length == 1 && m.containsKey('*');
  }

  /// 某步骤涉及的全部知识点（用于步骤星级 = 其下知识点最低星）。
  Set<String> kpsOf(int unit, String step) {
    final m = _units['$unit']?[step];
    if (m == null || m.isEmpty) return {_fallback(unit, step)};
    return m.values.toSet();
  }

  /// 内容包清单里登记的全部知识点（不含兜底编号，成长一页用，CH-80）。
  Set<String> get allKnowledgePoints => {
    for (final u in _units.values)
      for (final s in u.values) ...s.values,
  };
}
