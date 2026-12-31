import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/catalog/math_catalog.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:shared/widgets/scene_assets.dart';

/// 40 课都有自己的课图，不再退回单元图。
/// #9065（u1l3、u6l1～l3、u7l2 共 5 张）在审，合并前暂豁免；合并后删掉下面的集合。
const _pendingFromPr9065 = {(1, 3), (6, 1), (6, 2), (6, 3), (7, 2)};
// u1l1、u1l2 的图等「第一屏讲解片入口」PR 合并后再登记：有舞台图的课第一屏走同屏版，目前没有讲解入口，
// 而讲解测试用的正是第 1 单元首课。
const _pendingFilmEntry = {(1, 1), (1, 2)};

void main() {
  test('40 课每课都有课图（待 #9065 与讲解入口 PR 的 7 课除外）', () {
    final lessons = MathCatalogRegistry.current.lessons;
    expect(lessons.length, 40);
    final missing = [
      for (final l in lessons)
        if (SceneAssets.lessonPath('math', l.unitNo, l.lessonNo) == null &&
            !_pendingFromPr9065.contains((l.unitNo, l.lessonNo)) &&
            !_pendingFilmEntry.contains((l.unitNo, l.lessonNo)))
          'u${l.unitNo}l${l.lessonNo}',
    ];
    expect(missing, isEmpty, reason: '没有课图的课：$missing');
  });
}
