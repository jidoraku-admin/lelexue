import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/lesson_play_probe.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('没有场景数据的单元：听音摆放、摆摊找零、捞食材标为不可玩', () async {
    // 单元文件不存在 → 三个都不可玩；与数据无关的游戏不受影响。
    final r = await unavailableLessonGames('assets/data/pep/unit99.json', [
      'listen_place',
      'shop_stall',
      'fish_food',
      'word_drag',
    ]);
    expect(r, {'listen_place', 'shop_stall', 'fish_food'});
  });

  test('有数据的单元不灰', () async {
    final r = await unavailableLessonGames('assets/data/pep/unit1.json', [
      'word_drag',
      'match_clear',
    ]);
    expect(r, isEmpty);
  });

  test('课本小活动（EN-T-511）：只有有数据的单元可玩', () async {
    expect(
      await unavailableLessonGames('assets/data/pep/unit3.json', ['listen_do']),
      isEmpty,
    );
    expect(
      await unavailableLessonGames('assets/data/pep/unit6.json', [
        'count_parts',
        'odd_even',
      ]),
      isEmpty,
    );
    expect(
      await unavailableLessonGames('assets/data/pep/unit1.json', [
        'listen_do',
        'count_parts',
        'odd_even',
      ]),
      {'listen_do', 'count_parts', 'odd_even'},
    );
  });
}
