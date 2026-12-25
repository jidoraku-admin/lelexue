import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/domain/textbook_point_adapter.dart';

// 配对消除·字词：每课只用本课生字卡里的字和词语，不整单元共用。

void main() {
  test('26 课每课都能用本课生字卡配出字词对，字在词里、空缺不重复、全部来自本课', () {
    var lessons = 0;
    for (var u = 1; u <= 8; u++) {
      final j =
          jsonDecode(
                File(
                  '$testVolumeDir/chinese-learn-unit$u.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>;
      final unit = UnitLearn.fromJson(j);
      for (final l in unit.lessons) {
        lessons++;
        final cfg = buildLessonWordLinkConfig(
          l.charCards,
          (_) {},
          idPrefix: 'wl-$u-${l.lesson}',
        );
        expect(cfg, isNotNull, reason: '第 ${l.lesson} 课对子不足 3 个');
        final blanks = <String>{};
        for (final p in cfg!.pairs) {
          final ch = p.$1.prompt;
          expect(l.charCards.containsKey(ch), isTrue, reason: '$ch 不是本课生字');
          final word = p.$2.prompt.replaceFirst('（ ）', ch);
          expect(
            l.charCards[ch]!.words.contains(word),
            isTrue,
            reason: '第 ${l.lesson} 课「$word」不在「$ch」的生字卡词语里',
          );
          expect(blanks.add(p.$2.prompt), isTrue, reason: '空缺重复');
        }
        expect(cfg.pairs.length, lessThanOrEqualTo(8));
      }
    }
    expect(lessons, 26);
  });

  test('不同课的字词对不同（第 2 课不再练第 1 课的字词）', () {
    UnitLearn load(int u) => UnitLearn.fromJson(
      jsonDecode(File('$testVolumeDir/chinese-learn-unit$u.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    final u1 = load(1);
    Set<String> chars(int lesson) => {
      for (final p in buildLessonWordLinkConfig(
        u1.forLesson(lesson)!.charCards,
        (_) {},
        idPrefix: 'x',
      )!.pairs)
        p.$1.prompt,
    };
    expect(chars(1).intersection(chars(2)), isEmpty);
  });
}
