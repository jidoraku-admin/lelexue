import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/catalog/math_catalog.dart';
import 'package:shared/widgets/scene_assets.dart';

/// 40 课都有自己的课图，不再退回单元图。
void main() {
  test('40 课每课都有课图', () {
    final lessons = MathCatalogRegistry.current.lessons;
    expect(lessons.length, 40);
    final missing = [
      for (final l in lessons)
        if (SceneAssets.lessonPath('math', l.unitNo, l.lessonNo) == null)
          'u${l.unitNo}l${l.lessonNo}',
    ];
    expect(missing, isEmpty, reason: '没有课图的课：$missing');
  });
}
