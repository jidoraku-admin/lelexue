import 'dart:convert';

import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/slices/chem_svg.dart';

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
}
