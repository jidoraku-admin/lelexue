// MA-95：每课要么打开 mainGame，要么写明不做操作玩法的理由；待补玩法数据的课单列，补完须从名单删除。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';

void main() {
  // 还没有玩法数据、也未写理由的课（MA-95 后续补数据）。
  const pending = {'1-1', '1-2', '3-3', '5-2', '6-6'};

  test('每课有 mainGame 或理由，待补名单不多不少', () {
    final missing = <String>{};
    for (final l in mathLessonManifest) {
      final id = '${l.unitNo}-${l.lessonNo}';
      final hasGame = l.mainGame != null && l.mainGame!.isNotEmpty;
      final hasReason = l.noGameReason != null && l.noGameReason!.isNotEmpty;
      if (hasGame && hasReason) fail('$id 既有 mainGame 又写了不做玩法的理由');
      if (!hasGame && !hasReason) missing.add(id);
    }
    expect(missing, pending);
  });
}
