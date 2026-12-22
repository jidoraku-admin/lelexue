import 'dart:convert';

import 'english_assets.dart';
import 'english_edition.dart';

/// 缺图时回退的学科主插画（视觉 v2 §4：不显示占位字）。
const String fallbackThumbAsset = 'assets/art/pep/units/subject.svg';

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

  /// 单元缩略图资源路径（目录数据 index.json 的 thumb，视觉 v2 §4）；缺省时用 [fallbackThumbAsset]。
  final String? thumbAsset;

  String get thumb => thumbAsset ?? fallbackThumbAsset;

  bool get isValidated => validation == 'passed';
}

class UnitIndex {
  const UnitIndex();

  /// 册别名（index.json 的 editionTitle，如「人教版三年级上」）；缺省为空串，换版本只换数据。
  Future<String> editionTitle() async {
    final raw = await englishBundle.loadString(
      '${englishEditionBase('assets/data')}/index.json',
    );
    return ((jsonDecode(raw) as Map<String, dynamic>)['editionTitle']
            as String?) ??
        '';
  }

  Future<List<UnitIndexEntry>> load() async {
    final raw = await englishBundle.loadString(
      '${englishEditionBase('assets/data')}/index.json',
    );
    final units = (jsonDecode(raw) as Map<String, dynamic>)['units'] as List;
    return [
      for (final u in units)
        UnitIndexEntry(
          assetPath:
              '${englishEditionBase('assets/data')}/${(u as Map)['file']}',
          code: u['code'] as String,
          title: u['title'] as String,
          validation: u['validation'] as String,
          thumbAsset: u['thumb'] as String?,
        ),
    ];
  }
}
