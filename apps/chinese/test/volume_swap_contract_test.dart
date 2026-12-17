import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/asset_paths.dart';
import 'package:lelexue_chinese/data/concept_animations.dart';
import 'package:lelexue_chinese/data/story_loader.dart';
import 'package:lelexue_chinese/data/unit_loader.dart';

/// 资源包假体：只认临时目录里的文件，键不存在时抛 FlutterError（与真实资源包一致）。
class _DirBundle extends CachingAssetBundle {
  _DirBundle(this.root);
  final Directory root;

  @override
  Future<ByteData> load(String key) => throw UnimplementedError(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final f = File('${root.path}/$key');
    if (!f.existsSync()) throw FlutterError('Unable to load asset: $key');
    return f.readAsStringSync();
  }
}

/// 「第二册假数据」契约（CH-69-c，决定 0082 第 9～12 条）：
/// 临时目录放一份别的版本、别的册的数据，不改任何 .dart，只传版本、册编码即可读到。
void main() {
  test('缺省版本、册是当前册，资源键落在 assets/<版本>/<册>/ 下', () {
    expect(defaultChineseEdition, 'tongbian');
    expect(defaultChineseVolume, 'g3a');
    expect(unitAssetKeys(1), [
      'packages/lelexue_chinese/assets/tongbian/g3a/chinese-unit1.json',
      'assets/tongbian/g3a/chinese-unit1.json',
    ]);
  });

  test('换成别的版本、册，只换数据即可读到单元、接龙与剧情', () async {
    final tmp = Directory.systemTemp.createTempSync('ch_volume_swap_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final dir = Directory('${tmp.path}/assets/fakeed/g4b')
      ..createSync(recursive: true);

    final base = '${chineseVolumeDir()}/chinese-unit1';
    final unit = jsonDecode(
      File('$base.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    unit['grade'] = 4;
    unit['volume'] = 2;
    File('${dir.path}/chinese-unit1.json').writeAsStringSync(jsonEncode(unit));
    File(
      '${dir.path}/chinese-unit1-wordchain-items.json',
    ).writeAsStringSync(File('$base-wordchain-items.json').readAsStringSync());
    File('${dir.path}/chinese-story-ch1.json').writeAsStringSync(
      File('${chineseVolumeDir()}/chinese-story-ch1.json').readAsStringSync(),
    );

    File('${dir.path}/chinese-concept-animations.json').writeAsStringSync(
      File('${chineseVolumeDir()}/chinese-concept-animations.json')
          .readAsStringSync(),
    );

    final bundle = _DirBundle(tmp);
    expect(await loadConceptAnimations(bundle, 'fakeed', 'g4b'), isNotEmpty);
    final data = await loadUnitData(1, bundle, 'fakeed', 'g4b');
    expect(data.matchPairs, isNotEmpty);
    expect(await loadWordChainRounds(1, bundle, 'fakeed', 'g4b'), isNotEmpty);
    expect((await loadStoryChapter(1, bundle, 'fakeed', 'g4b')).chapter, 1);

    // 缺省册在该临时目录里没有数据：不会串到别的册。
    await expectLater(loadUnitData(1, bundle), throwsA(isA<FlutterError>()));
    // 假册没有第 2 单元：报错，不回退。
    await expectLater(
      loadUnitData(2, bundle, 'fakeed', 'g4b'),
      throwsA(isA<FlutterError>()),
    );
  });

  test('lib 里除 asset_paths.dart 外不写死版本、册的资源路径', () {
    final bad = RegExp(r'assets/(tongbian|data|voice)\b|tongbian/g3a');
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.endsWith('asset_paths.dart')) continue;
      final hit = bad.firstMatch(
        f
            .readAsStringSync()
            .split('\n')
            .where((l) {
              final t = l.trimLeft();
              return !t.startsWith('//') && !t.startsWith('///');
            })
            .join('\n'),
      );
      expect(hit, isNull, reason: f.path);
    }
  });

  test('pubspec 逐目录声明当前册，旧的平铺目录已不存在', () {
    final pub = File('pubspec.yaml').readAsStringSync();
    expect(pub, contains('- assets/tongbian/g3a/'));
    bool hasFiles(String d) =>
        Directory(d).existsSync() &&
        Directory(d).listSync(recursive: true).whereType<File>().isNotEmpty;
    expect(hasFiles('assets/data'), isFalse);
    expect(hasFiles('assets/voice'), isFalse);
    expect(hasFiles('assets/art/story'), isFalse);
  });
}
