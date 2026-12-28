import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_assets.dart';
import 'package:lelexue_chemistry/slices/chem_svg.dart';
import 'package:material_ui/material_ui.dart';

/// C-IN-230：hub 里单元图只在 packages/lelexue_chemistry/ 下；ChemSvg 必须走回退，不能只读原路径。
const _svg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 10">'
    '<rect width="10" height="10" fill="red"/></svg>';

class _PackageOnlyBundle extends CachingAssetBundle {
  final List<String> asked = [];

  @override
  Future<ByteData> load(String key) async {
    asked.add(key);
    if (!key.startsWith('packages/lelexue_chemistry/')) {
      throw FlutterError('Unable to load asset: $key');
    }
    final b = Uint8List.fromList(_svg.codeUnits);
    return ByteData.view(b.buffer);
  }
}

void main() {
  setUp(ChemistryAssetBundle.resetOrder);

  test('hub 里只有包路径时，七张单元图都能读到', () async {
    final parent = _PackageOnlyBundle();
    final bundle = ChemistryAssetBundle(parent);
    for (var i = 1; i <= 7; i++) {
      final key = 'assets/rj/g9a/images/units/unit0$i.svg';
      final data = await bundle.load(key);
      expect(data.lengthInBytes, greaterThan(0), reason: 'unit0$i');
      expect(parent.asked, contains(chemistryPackagedKey(key)));
    }
  });

  testWidgets('ChemSvg 在只有包路径的资源包下也能读到图', (tester) async {
    final parent = _PackageOnlyBundle();
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: parent,
        child: const MaterialApp(
          home: ChemSvg('assets/rj/g9a/images/units/unit01.svg', size: 40),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump();
    expect(
      parent.asked,
      contains(
        'packages/lelexue_chemistry/assets/rj/g9a/images/units/unit01.svg',
      ),
    );
    expect(find.byType(SvgPicture), findsOneWidget);
  });
}
