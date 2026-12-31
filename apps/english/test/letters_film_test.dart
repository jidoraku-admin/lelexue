import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/explain_page.dart';

/// 字母页单独配讲解片：目前只有 Unit 1 有「字母 A–D」成片，Unit 2～6 没有（不补片，列缺口）。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Unit 1 字母页有讲解片，且是可播的已定稿片', () async {
    final l = await loadLettersFilm('Unit 1');
    expect(l, isNotNull);
    expect(l!.lessonId, 'u1-letters');
    expect(l.playableClip, isNotNull);
    expect(l.playableClip!.videoPath, contains('en-u1-clip-03'));
  });

  test('Unit 2～6 暂无字母片，返回 null（页面不显示按钮）', () async {
    for (var u = 2; u <= 6; u++) {
      expect(await loadLettersFilm('Unit $u'), isNull, reason: 'Unit $u');
    }
    expect(await loadLettersFilm('abc'), isNull);
  });
}
