import 'dart:convert';

import 'package:flutter/services.dart';

/// 词句 → 知识点编码（EN-T-802，映射在数据文件 assets/data/pep/kp-idmap.json + kp-terms.json，随册走，换册只换文件）。
class KpCodes {
  KpCodes(this.points, {this.names = const {}});

  /// 知识点编码 → 中文名（结算页小结用）。
  final Map<String, String> names;

  final List<KpPoint> points;

  /// 读 kp-idmap.json（统一格式：mapId→serviceId）与 kp-terms.json（点对应的词句），都在 assets，随册走。
  static Future<KpCodes> load(AssetBundle bundle) async {
    final idmap = jsonDecode(
      await bundle.loadString('assets/data/pep/kp-idmap.json'),
    ) as Map<String, dynamic>;
    final terms = jsonDecode(
      await bundle.loadString('assets/data/pep/kp-terms.json'),
    ) as Map<String, dynamic>;
    return KpCodes.fromJson(idmap, terms);
  }

  factory KpCodes.fromJson(
    Map<String, dynamic> idmap,
    Map<String, dynamic> terms,
  ) {
    final t = terms['terms'] as Map<String, dynamic>;
    final names = (terms['names'] as Map<String, dynamic>? ?? const {});
    return KpCodes(
      names: {
        for (final e in idmap['map'] as List)
          if (names[e['mapId']] != null)
            e['serviceId'] as String: names[e['mapId']] as String,
      },
      [
        for (final e in idmap['map'] as List)
          KpPoint(
            point: e['mapId'] as String,
            code: e['serviceId'] as String,
            terms: [
              for (final x in (t[e['mapId']] as List? ?? [])) x as String,
            ],
          ),
      ],
    );
  }

  static String _norm(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r"[^a-z0-9' ]+"), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// 一个词或句子属于哪个知识点编码；没有对应返回 null。
  /// 多个点都命中时取命中词最长的；[unit]（如 `u03`）给出时只看该单元的点。
  /// 本单元里没有命中时，退到其他单元（对话里会用到前面单元学过的句子）。
  String? codeOf(String text, {String? unit}) {
    final own = _codeOf(text, unit);
    return own ?? (unit == null ? null : _codeOf(text, null));
  }

  String? _codeOf(String text, String? unit) {
    final t = ' ${_norm(text)} ';
    String? best;
    var bestLen = 0;
    for (final p in points) {
      if (unit != null && !p.code.contains('.$unit.')) continue;
      for (final term in p.terms) {
        final n = _norm(term);
        if (n.isEmpty || n.length <= bestLen) continue;
        if (t.contains(' $n ') ||
            t.contains(' ${n}s ') ||
            t.contains(' ${n}es ')) {
          best = p.code;
          bestLen = n.length;
        }
      }
    }
    return best;
  }
}

class KpPoint {
  const KpPoint({required this.point, required this.code, required this.terms});
  final String point;
  final String code;
  final List<String> terms;
}
