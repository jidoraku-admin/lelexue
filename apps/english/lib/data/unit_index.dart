import 'dart:convert';

import 'english_assets.dart';
import 'english_edition.dart';

/// 单元索引（assets/data/index.json，由导出脚本生成）。
class UnitIndexEntry {
  const UnitIndexEntry({
    required this.assetPath,
    required this.code,
    required this.title,
    required this.validation,
    this.thumbAsset,
  });

  final String assetPath;
  final String code;
  final String title;
  final String validation;

  /// 单元缩略图（SVG 资源路径，由目录数据声明；缺省时界面回退英语主插画）。
  final String? thumbAsset;

  bool get isValidated => validation == 'passed';
}

class UnitIndex {
  const UnitIndex();

  Future<List<UnitIndexEntry>> load() async {
    final raw = await englishBundle.loadString('${englishEditionBase('assets/data')}/index.json');
    final units = (jsonDecode(raw) as Map<String, dynamic>)['units'] as List;
    return [
      for (final u in units)
        UnitIndexEntry(
          assetPath: '${englishEditionBase('assets/data')}/${(u as Map)['file']}',
          code: u['code'] as String,
          title: u['title'] as String,
          validation: u['validation'] as String,
          thumbAsset: u['thumb'] as String?,
        ),
    ];
  }
}
