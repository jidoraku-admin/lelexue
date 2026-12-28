import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lelexue_chemistry/content/chemistry_assets.dart';
import 'package:lelexue_chemistry/slices/chem_svg.dart';
import 'package:material_ui/material_ui.dart';

/// C-IN-230：hub 里资源只在包路径下，单元图不得 404。
class _PackagedOnly extends CachingAssetBundle {
  final List<String> requested = [];
  @override
  Future<ByteData> load(String key) async {
    requested.add(key);
    if (!key.startsWith('packages/lelexue_chemistry/')) {
      throw FlutterError('Unable to load asset: $key (404)');
    }
    return ByteData.sublistView(Uint8List.fromList(utf8.encode('<svg/>')));
  }
}

void main() {
  test('包路径下才有的单元图，经 ChemSvg 的资源包能读到', () async {
    final parent = _PackagedOnly();
    final b = ChemSvg.bundleFor(parent);
    final d = await b.load('assets/rj/g9a/images/units/unit01.svg');
    expect(d.lengthInBytes, greaterThan(0));
    expect(
      parent.requested.last,
      'packages/lelexue_chemistry/assets/rj/g9a/images/units/unit01.svg',
    );
  });

  test('同一父包只包一次', () {
    final parent = _PackagedOnly();
    expect(
      identical(ChemSvg.bundleFor(parent), ChemSvg.bundleFor(parent)),
      isTrue,
    );
  });

  // hub：首次读取回退到包路径后记住顺序，之后每张图都直接走包路径，不再发出原路径请求。
  test('hub 里首次回退成功后，其余单元图不再请求原路径', () async {
    ChemistryAssetBundle.resetOrder();
    addTearDown(ChemistryAssetBundle.resetOrder);
    final parent = _HubBundle();
    final b = ChemistryAssetBundle(parent);
    await b.load('assets/rj/g9a/images/units/unit01.svg');
    parent.requested.clear();
    for (var i = 2; i <= 7; i++) {
      await b.load('assets/rj/g9a/images/units/unit0$i.svg');
    }
    final plain = parent.requested.where((k) => !k.startsWith('packages/'));
    expect(plain, isEmpty, reason: '不应请求原路径：${parent.requested}');
  });

  // 修后单元图的 golden：hub 式资源包（只有包路径）下，单元图真的画出来。
  testWidgets('hub 式资源包下单元图正常显示（golden）', (tester) async {
    ChemistryAssetBundle.resetOrder();
    addTearDown(ChemistryAssetBundle.resetOrder);
    final parent = _HubBundle();
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: parent,
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: ChemSvg(
                'assets/rj/g9a/images/units/unit01.svg',
                size: 160,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    expect(find.byType(SvgPicture), findsOneWidget);
    await expectLater(
      find.byType(ChemSvg),
      matchesGoldenFile('goldens/chem_svg_hub_unit01.png'),
    );
    // 首次读取先试一次原路径（用来判断是不是在 hub 里），回退成功后包路径优先。
    expect(
      parent.requested.last,
      'packages/lelexue_chemistry/assets/rj/g9a/images/units/unit01.svg',
    );
  });
}

/// 模拟 hub：只有 packages/lelexue_chemistry/ 下读得到，读真实文件内容。
class _HubBundle extends CachingAssetBundle {
  final List<String> requested = [];
  static const _prefix = 'packages/lelexue_chemistry/';

  @override
  Future<ByteData> load(String key) async {
    requested.add(key);
    if (!key.startsWith(_prefix)) {
      throw FlutterError('Unable to load asset: $key (404)');
    }
    final bytes = File(key.substring(_prefix.length)).readAsBytesSync();
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }
}
