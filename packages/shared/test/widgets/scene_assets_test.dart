// SceneAssets：已登记的资源返回非 null 且文件真实存在；未登记返回 null；
// 目录里的图都要登记，pubspec 登记了目录（追加新图时漏登记会在这里失败）。
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/scene_assets.dart';

void main() {
  test('登记表里的每个资源：文件存在、体积合理', () {
    for (final p in SceneAssets.registered) {
      final f = File('assets/$p');
      expect(f.existsSync(), isTrue, reason: p);
      expect(f.lengthSync(), lessThan(150 * 1024), reason: '$p 超过 150KB');
    }
  });

  test('assets/scenes 与 assets/characters 下的图都已登记', () {
    final onDisk = <String>{
      for (final d in ['scenes', 'characters'])
        for (final e in Directory('assets/$d').listSync(recursive: true))
          if (e is File && e.path.endsWith('.webp'))
            e.path.substring('assets/'.length),
    };
    expect(onDisk.difference(SceneAssets.registered), isEmpty);
  });

  test('pubspec 登记了每个资源目录', () {
    final y = File('pubspec.yaml').readAsStringSync();
    for (final d in SceneAssets.registered.map((p) => p.substring(0, p.lastIndexOf('/') + 1)).toSet()) {
      expect(y.contains('- assets/$d'), isTrue, reason: d);
    }
  });

  test('已登记 → 非 null；未登记 → null', () {
    for (final s in ['math', 'english', 'chinese', 'physics', 'chemistry']) {
      expect(SceneAssets.banner(s), isNotNull, reason: s);
      expect(SceneAssets.bannerPath(s), 'scenes/$s/banner.webp');
    }
    expect(SceneAssets.banner('home'), isNotNull);
    const counts = {
      'math': 7,
      'english': 6,
      'chinese': 8,
      'physics': 6,
      'chemistry': 7,
    };
    counts.forEach((s, n) {
      for (var u = 1; u <= n; u++) {
        expect(SceneAssets.unit(s, u), isNotNull, reason: '$s U$u');
      }
      expect(SceneAssets.unit(s, n + 1), isNull, reason: '$s 超出单元数');
    });
    expect(SceneAssets.unitThumb('math', 99), isNull);
    expect(SceneAssets.unitThumb('math', null, fallback: const SizedBox()),
        isA<SizedBox>());
    expect(SceneAssets.lesson('math', 2, 1), isNotNull);
    expect(SceneAssets.lesson('math', 2, 2), isNotNull);
    expect(SceneAssets.lesson('math', 5, 9), isNull);
    expect(SceneAssets.banner('nope'), isNull);
    for (final c in [
      'lele_wave', 'shishi_pencil', 'shishi_explain', 'zh_xiaoya_happy',
      'zh_xiaoya_explain', 'en_frog_happy', 'en_frog_explain',
      'ph_chen_explain', 'ph_zixuan_hand', 'ch_chen_beaker', 'ch_ruoqing',
    ]) {
      expect(SceneAssets.character(c), isNotNull, reason: c);
    }
    expect(SceneAssets.character('nobody'), isNull);
  });

  testWidgets('真实渲染：已登记图能解码出来（不走 errorBuilder）', (t) async {
    final w = SceneAssets.banner('home')!;
    await t.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(width: 300, height: 120, child: w),
    ));
    await t.runAsync(() async {
      final img = t.widget<Image>(find.byType(Image));
      await precacheImage(img.image, t.element(find.byType(Image)));
    });
    await t.pump();
    expect(t.takeException(), isNull);
  });
}
