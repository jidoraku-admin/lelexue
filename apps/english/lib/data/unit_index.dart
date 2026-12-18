import 'dart:convert';

import 'english_assets.dart';

/// 单元索引（assets/data/index.json，由导出脚本生成）。
class UnitIndexEntry {
  const UnitIndexEntry({
    required this.assetPath,
    required this.code,
    required this.title,
    required this.validation,
  });

  final String assetPath;
  final String code;
  final String title;
  final String validation;

  bool get isValidated => validation == 'passed';
}

class UnitIndex {
  UnitIndex({String? indexPath}) : indexPath = indexPath ?? defaultIndexPath;

  /// 默认读 PEP 三上索引（决定 0082）；精通版旧索引在 EN-T-273 清理前可显式传 [legacyIndexPath]。
  static const pepIndexPath = 'assets/data/pep/index.json';

  /// 当前默认索引；仅测试可改（精通版旧流程测试在 EN-T-273 清理前仍读旧索引）。
  static String defaultIndexPath = pepIndexPath;
  static const legacyIndexPath = 'assets/data/index.json';

  final String indexPath;

  Future<List<UnitIndexEntry>> load() async {
    final raw = await englishBundle.loadString(indexPath);
    final dir = indexPath.substring(0, indexPath.lastIndexOf('/') + 1);
    final units = (jsonDecode(raw) as Map<String, dynamic>)['units'] as List;
    return [
      for (final u in units)
        UnitIndexEntry(
          assetPath: '$dir${(u as Map)['file']}',
          code: u['code'] as String,
          title: u['title'] as String,
          validation: u['validation'] as String,
        ),
    ];
  }
}
