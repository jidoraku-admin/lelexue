import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import '../domain/boss_decoration.dart';
import 'english_assets.dart';
import 'english_edition.dart';

/// editions.json 里一个已发布的册。
class EnglishVolumeEntry {
  const EnglishVolumeEntry({
    required this.edition,
    required this.volume,
    required this.catalog,
  });

  final String edition;
  final String volume;

  /// catalog.json 相对 assets/ 的路径（契约 1.4）。
  final String catalog;
}

/// assets/editions.json 的解析结果（契约 1.3）。
class EnglishEditions {
  const EnglishEditions({
    required this.defaultEdition,
    required this.defaultVolume,
    required this.published,
  });

  final String defaultEdition;
  final String defaultVolume;
  final List<EnglishVolumeEntry> published;

  static const String assetPath = 'assets/editions.json';

  static EnglishEditions parse(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final out = <EnglishVolumeEntry>[];
    for (final ed in (j['editions'] as List? ?? const [])) {
      final e = ed as Map<String, dynamic>;
      for (final g in (e['grades'] as List? ?? const [])) {
        for (final v in ((g as Map)['volumes'] as List? ?? const [])) {
          final m = v as Map<String, dynamic>;
          if (m['status'] != 'published') continue;
          out.add(
            EnglishVolumeEntry(
              edition: e['code'] as String,
              volume: m['code'] as String,
              catalog: m['catalog'] as String,
            ),
          );
        }
      }
    }
    return EnglishEditions(
      defaultEdition: j['defaultEdition'] as String,
      defaultVolume: j['defaultVolume'] as String,
      published: out,
    );
  }

  bool has(String edition, String volume) =>
      published.any((v) => v.edition == edition && v.volume == volume);

  /// 解析要进入的册：null、未发布或不存在时回落缺省册，不报错（契约 2.2）。
  EnglishVolume resolve({String? edition, String? volume}) {
    final ok = edition != null && volume != null && has(edition, volume);
    final ed = ok ? edition : defaultEdition;
    final vol = ok ? volume : defaultVolume;
    return EnglishVolume(
      edition: ed,
      volume: vol,
      isDefault: ed == defaultEdition && vol == defaultVolume,
    );
  }
}

/// 读 editions.json 并选定册；入口与 main 在渲染任何页面前调用。
///
/// [bundle] 缺省用 [englishBundle]；测试配置传磁盘读取的资源包，避免动到全局资源包的缓存与顺序判定。
Future<EnglishVolume> ensureEnglishVolume({
  String? edition,
  String? volume,
  AssetBundle? bundle,
}) async {
  final b = bundle ?? englishBundle;
  final raw = await b.loadString(EnglishEditions.assetPath);
  final v = EnglishEditions.parse(raw)
      .resolve(edition: edition, volume: volume);
  setEnglishVolume(v);
  await _loadVolumeIndexExtras(b);
  return v;
}

/// 读当前册 index.json 里随单元声明的内容：Boss 奖励、概念动画（没有声明就是没有）。
Future<void> _loadVolumeIndexExtras(AssetBundle bundle) async {
  final base = englishEditionBase('assets/data');
  try {
    final j = jsonDecode(
      await bundle.loadString('$base/index.json'),
    ) as Map<String, dynamic>;
    final rewards = <BossReward>[];
    final concepts = <String>{};
    for (final u in (j['units'] as List? ?? const [])) {
      final m = u as Map<String, dynamic>;
      final deco = (m['bossDecorations'] as List?)?.cast<String>();
      if (deco != null && deco.isNotEmpty) {
        rewards.add(BossReward(unit: m['code'] as String, decorationIds: deco));
      }
      if (m['concepts'] == true) concepts.add('$base/${m['file']}');
    }
    englishBossRewards = rewards;
    englishConceptUnitAssets = concepts;
  } catch (_) {
    englishBossRewards = const [];
    englishConceptUnitAssets = const {};
  }
}
