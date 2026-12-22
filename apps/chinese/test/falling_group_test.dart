import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/unit_loader.dart';

/// CH-64-a：8 课（2、5、8、11、13、20、22、25）的「找字」用按课找字组，不再显示「题目补充中」。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const groupLessons = {
    1: [2],
    2: [5],
    3: [8],
    4: [11, 13],
    7: [20, 22],
    8: [25],
  };

  test('按课找字组：每课都有目标字与干扰字，题干偏旁与目标字一致', () async {
    for (final e in groupLessons.entries) {
      final data = await loadUnitData(e.key);
      for (final l in e.value) {
        final d = data.forLesson(l);
        expect(d.fallingTargets, isNotEmpty, reason: '第 $l 课');
        expect(d.fallingDistractors, isNotEmpty, reason: '第 $l 课');
        final r = d.fallingTargets.first.radical;
        // CH-94：字形辨认组（选本课要认的字）不按偏旁判。
        if (d.fallingQuestion.contains('要认的字')) {
          expect(r, '生字');
          expect(d.fallingDistractors.every((t) => t.radical == '他课字'), isTrue);
          continue;
        }
        expect(d.fallingQuestion, contains('「$r」'));
        expect(d.fallingTargets.every((t) => t.radical == r), isTrue);
        expect(d.fallingDistractors.every((t) => t.radical != r), isTrue);
      }
    }
  });
}
