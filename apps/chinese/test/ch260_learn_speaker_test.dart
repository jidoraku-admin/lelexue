// CH-260：学习页每屏「朗读」喇叭——没有录音的读法不再点了没声音，整屏都没录音时置灰；有录音的只读有录音的字。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/char_voice.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/ui/learn_page.dart';
import 'package:material_ui/material_ui.dart';

import 'volume_paths.dart';

UnitLearn _unit(int u) => UnitLearn.fromJson(
  jsonDecode(
    File('$testVolumeDir/chinese-learn-unit$u.json').readAsStringSync(),
  ) as Map<String, dynamic>,
);

void main() {
  testWidgets('第 15 课第 6 屏只读「蒲」（pu2 没有录音）：喇叭置灰', (t) async {
    final lesson = _unit(5).lessons.firstWhere((l) => l.lesson == 15);
    final i = 5;
    expect(lesson.screens[i].speak, ['蒲']);
    expect(CharVoice.hasReading(lesson.charCards['蒲']!.pinyin), isFalse);
    final said = <String>[];
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(
          lesson: lesson,
          startScreen: i,
          onComplete: () {},
          onSpeak: said.add,
        ),
      ),
    );
    await t.pump();
    final b = t.widget<IconButton>(find.byKey(const ValueKey('learn-speaker')));
    expect(b.onPressed, isNull);
  });

  testWidgets('第 15 课第 2 屏混有「蒲」：喇叭可点，只读有录音的字', (t) async {
    final lesson = _unit(5).lessons.firstWhere((l) => l.lesson == 15);
    final said = <String>[];
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(
          lesson: lesson,
          startScreen: 1,
          onComplete: () {},
          onSpeak: said.add,
        ),
      ),
    );
    await t.pump();
    await t.tap(find.byKey(const ValueKey('learn-speaker')));
    await t.pump(const Duration(seconds: 5));
    expect(said, isNotEmpty);
    expect(said, isNot(contains('蒲')));
  });

  test('读音目录在 pubspec 里声明，且每个可播的读法都有文件（hub 经包路径取）', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('assets/tongbian/g3a/voice/syllables/'),
    );
    var checked = 0;
    for (var u = 1; u <= 8; u++) {
      for (final l in _unit(u).lessons) {
        for (final c in l.charCards.values) {
          if (!CharVoice.hasReading(c.pinyin)) continue;
          checked++;
          expect(
            File(
              'assets/tongbian/g3a/voice/syllables/${CharVoice.fileName(c.pinyin)}',
            ).existsSync(),
            isTrue,
            reason: c.pinyin,
          );
        }
      }
    }
    expect(checked, greaterThan(300));
  });
}
