// CH-204：缩略图与课图按运行环境一次选对资源键，不再先请求不存在的路径（hub 里的 404）。
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/ui/lesson_art.dart';
import 'package:lelexue_chinese/ui/resolved_svg.dart';
import 'package:lelexue_chinese/ui/unit_thumb.dart';

const _svg =
    '<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10">'
    '<rect width="10" height="10"/></svg>';

/// 只认清单里的键；任何不在清单里的加载都记为 404。
class _FakeBundle extends CachingAssetBundle {
  _FakeBundle(this.keys);
  final Set<String> keys;
  final List<String> loaded = [];
  final List<String> missed = [];

  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      final m = <String, List<Map<String, Object>>>{
        for (final k in keys)
          k: [
            {'asset': k},
          ],
      };
      return const StandardMessageCodec().encodeMessage(m)!;
    }
    if (keys.contains(key)) {
      loaded.add(key);
      return ByteData.sublistView(Uint8List.fromList(utf8.encode(_svg)));
    }
    missed.add(key);
    throw FlutterError('404 $key');
  }
}

Future<void> _pump(WidgetTester t, _FakeBundle b, Widget child) async {
  resetResolvedSvgCache();
  await t.pumpWidget(
    DefaultAssetBundle(
      bundle: b,
      child: Directionality(textDirection: TextDirection.ltr, child: child),
    ),
  );
  await t.pumpAndSettle();
}

// 26 课都有情景图后，LessonArt 只在课号未知时才走矢量回退；这里直接测矢量图的路径选择（课图 + 主插画回退）。
Widget _lessonSvg() => SizedBox(
  height: 120,
  child: ResolvedSvg(paths: [lessonArtAsset(12), unitThumbFallback]),
);

void main() {
  const thumb = 'assets/tongbian/g3a/thumb/unit1.svg';
  const lesson = 'assets/tongbian/g3a/lesson/u4-l12.svg';
  const fallback = 'assets/art/zi-seed.svg';
  const pkg = 'packages/lelexue_chinese/';

  testWidgets('hub：只加载带包前缀的路径，没有 404', (t) async {
    final b = _FakeBundle({'$pkg$thumb', '$pkg$lesson', '$pkg$fallback'});
    await _pump(
      t,
      b,
      Column(
        children: [
          const UnitThumb(unit: null, package: 'lelexue_chinese'),
          _lessonSvg(),
        ],
      ),
    );
    expect(b.missed, isEmpty);
    expect(b.loaded, contains('$pkg$lesson'));
  });

  testWidgets('独立运行：只加载不带前缀的路径，没有 404', (t) async {
    final b = _FakeBundle({thumb, lesson, fallback});
    await _pump(t, b, _lessonSvg());
    expect(b.missed, isEmpty);
    expect(b.loaded, [lesson]);
  });

  testWidgets('课图缺失时回退主插画，仍无 404', (t) async {
    final b = _FakeBundle({'$pkg$fallback'});
    await _pump(t, b, _lessonSvg());
    expect(b.missed, isEmpty);
    expect(b.loaded, ['$pkg$fallback']);
  });

  test('resolveChineseAsset：传 package 只选包路径，都没有返回 null', () async {
    resetResolvedSvgCache();
    final b = _FakeBundle({'$pkg$thumb'});
    expect(
      await resolveChineseAsset(b, [
        thumb,
        fallback,
      ], package: 'lelexue_chinese'),
      '$pkg$thumb',
    );
    resetResolvedSvgCache();
    expect(await resolveChineseAsset(_FakeBundle({}), [thumb]), isNull);
  });
}
