import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_catalog.dart';
import 'package:lelexue_chemistry/content/chemistry_edition.dart';
import 'package:lelexue_chemistry/content/unit_manifest.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('目录里每一课都有配图 SVG，且无外链、无文字', () async {
    final catalog = await loadChemistryCatalog(rootBundle);
    expect(catalog.lessons, hasLength(28));
    for (final lesson in catalog.lessons) {
      final text = await rootBundle.loadString(lessonArtAssetPath(lesson.id));
      expect(text, contains('<svg'), reason: lesson.id);
      expect(text, isNot(contains('href')), reason: lesson.id);
      expect(text, isNot(contains('<text')), reason: lesson.id);
    }
  });

  test('缺图的课号取不到文件，回退学科主插画存在', () async {
    await expectLater(
      rootBundle.loadString(lessonArtAssetPath('u99.l1')),
      throwsA(anything),
    );
    final text = await rootBundle.loadString(
      chemistryAssetPath(chemistryMainIllustration),
    );
    expect(text, contains('<svg'));
  });
}
