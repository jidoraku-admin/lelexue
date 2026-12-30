// 语文版本与册清单（S-54-a 契约 1.3）：读 assets/editions.json，解析 hub 传来的版本、册。
// 未知或未 published 的版本册回落默认册，不报错、不白屏。
import 'dart:convert';

import 'package:flutter/services.dart';

import 'asset_paths.dart';

/// 一个版本下的一册。
class ChineseVolumeRef {
  const ChineseVolumeRef(this.edition, this.volume, this.published);
  final String edition;
  final String volume;
  final bool published;
}

class ChineseEditions {
  const ChineseEditions(this.defaultEdition, this.defaultVolume, this.volumes);

  /// editions.json 读不到时的兜底：只含编译期缺省册。
  const ChineseEditions.fallback()
    : defaultEdition = defaultChineseEdition,
      defaultVolume = defaultChineseVolume,
      volumes = const [
        ChineseVolumeRef(defaultChineseEdition, defaultChineseVolume, true),
      ];

  static const editionsAsset = 'assets/editions.json';

  final String defaultEdition;
  final String defaultVolume;
  final List<ChineseVolumeRef> volumes;

  static ChineseEditions parse(String source) {
    final m = jsonDecode(source) as Map<String, dynamic>;
    final vs = <ChineseVolumeRef>[
      for (final e in (m['editions'] as List).cast<Map<String, dynamic>>())
        for (final g in (e['grades'] as List).cast<Map<String, dynamic>>())
          for (final v in (g['volumes'] as List).cast<Map<String, dynamic>>())
            ChineseVolumeRef(
              e['code'] as String,
              v['code'] as String,
              v['status'] == 'published',
            ),
    ];
    return ChineseEditions(
      m['defaultEdition'] as String,
      m['defaultVolume'] as String,
      vs,
    );
  }

  /// 读 editions.json（先带包前缀，再不带）；读不到用 [ChineseEditions.fallback]。
  static Future<ChineseEditions> load([AssetBundle? bundle]) async {
    final b = bundle ?? rootBundle;
    for (final k in const [
      'packages/lelexue_chinese/$editionsAsset',
      editionsAsset,
    ]) {
      try {
        return parse(await b.loadString(k));
      } catch (_) {}
    }
    return const ChineseEditions.fallback();
  }

  bool isPublished(String edition, String volume) => volumes.any(
    (v) => v.published && v.edition == edition && v.volume == volume,
  );

  /// 解析 hub 传来的版本、册：缺省或未发布时回落默认册。
  (String, String) resolve(String? edition, String? volume) {
    if (edition != null &&
        volume != null &&
        isPublished(edition, volume)) {
      return (edition, volume);
    }
    return (defaultEdition, defaultVolume);
  }
}
