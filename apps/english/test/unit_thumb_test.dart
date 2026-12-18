import 'dart:convert';
import 'dart:io';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_english/data/unit_index.dart';
import 'package:lelexue_english/ui/unit_thumb.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('EN-T-284 每个单元都声明了缩略图，文件存在且是 SVG', () {
    final units =
        (jsonDecode(File('assets/data/pep/index.json').readAsStringSync())
                as Map)['units']
            as List;
    expect(units, isNotEmpty);
    for (final u in units) {
      final thumb = (u as Map)['thumb'] as String?;
      expect(thumb, isNotNull, reason: '${u['code']} 缺 thumb');
      final f = File(thumb!);
      expect(f.existsSync(), isTrue, reason: thumb);
      expect(f.readAsStringSync(), contains('<svg'));
    }
  });

  test('UnitIndex 读出 thumbAsset', () async {
    final list = await const UnitIndex().load();
    expect(list.every((e) => e.thumbAsset != null), isTrue);
  });

  test('缺图或图不存在时回退学科主插画', () async {
    expect(await UnitThumb.resolve(null), englishFallbackArt);
    expect(await UnitThumb.resolve(''), englishFallbackArt);
    expect(
      await UnitThumb.resolve('assets/art/pep/units/not_exist.svg'),
      englishFallbackArt,
    );
    expect(
      await UnitThumb.resolve('assets/art/pep/units/unit1.svg'),
      'assets/art/pep/units/unit1.svg',
    );
  });

  testWidgets('UnitThumb 渲染 64×64 的 SVG', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: UnitThumb(asset: 'assets/art/pep/units/unit3.svg')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(tester.getSize(find.byType(UnitThumb)), const Size(64, 64));
  });
}
