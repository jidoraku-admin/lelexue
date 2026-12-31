import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/explain_page.dart';

/// 单元片接入界面：Reading time 六部、复习单元一部；都用成片清单里已定稿的版本。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Unit 1～6 的 Reading time 都有可播的讲解片，版本取自成片清单', () async {
    const files = {
      1: 'en-u1-clip-02-f286c502-v6',
      2: 'en-u2-clip-02-60f78ee0-v3',
      3: 'en-u3-clip-02-8b6137cb-v4',
      4: 'en-u4-clip-02-ec650ccb-v3',
      5: 'en-u5-clip-02-50c5b17e-v3',
      6: 'en-u6-clip-02-c310e551-v2',
    };
    for (final e in files.entries) {
      final l = await loadReadingFilm('Unit ${e.key}');
      expect(l, isNotNull, reason: 'Unit ${e.key}');
      expect(l!.lessonId, 'u${e.key}-reading');
      expect(l.playableClip!.videoPath, contains(e.value));
    }
  });

  test('复习单元片可播；没有的单元返回 null', () async {
    final r = await loadReviewFilm();
    expect(r, isNotNull);
    expect(r!.playableClip!.videoPath, contains('en-u7-clip-01'));
    expect(await loadReadingFilm('Unit 9'), isNull);
    expect(await loadUnitFilm('Unit 2', '字母'), isNull);
  });

  test('第二单元讲解片用第八版（表哥）', () async {
    final raw = await loadExplainLesson('Unit 2', 1);
    expect(raw?.playableClip?.videoPath, contains('6cec8068-v8'));
  });
}
