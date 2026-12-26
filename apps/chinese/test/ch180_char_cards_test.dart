import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/ui/char_card_view.dart';

import 'volume_paths.dart';

/// CH-180：写字表+识字表每字有卡、提示句随字、释义不循环。
void main() {
  final units = <int, Map<String, dynamic>>{
    for (var u = 1; u <= 8; u++)
      u:
          jsonDecode(
                File('$testVolumeDir/chinese-learn-unit$u.json').readAsStringSync(),
              )
              as Map<String, dynamic>,
  };

  List<Map<String, dynamic>> lessonsOf(int u) =>
      (units[u]!['lessons'] as List).cast<Map<String, dynamic>>();

  test('每课写字表字都有字卡', () {
    for (final u in units.keys) {
      for (final l in lessonsOf(u)) {
        final cards = (l['charCards'] as Map).keys.toSet();
        for (final c in (l['writeChars'] as List? ?? const [])) {
          expect(cards, contains(c), reason: '${l['lessonId']} 缺 $c 的字卡');
        }
      }
    }
  });

  test('第 12 课「吞」有字卡', () {
    final l = lessonsOf(4).firstWhere((x) => x['lessonId'] == 'u4-l12');
    expect((l['charCards'] as Map).containsKey('吞'), isTrue);
  });

  test('释义不循环解释', () {
    final bad = RegExp(r'第.个字|名字里的用字');
    for (final u in units.keys) {
      for (final l in lessonsOf(u)) {
        (l['charCards'] as Map).forEach((ch, c) {
          expect(
            bad.hasMatch((c as Map)['meaning'] as String),
            isFalse,
            reason: '${l['lessonId']} $ch：${c['meaning']}',
          );
        });
      }
    }
    final cards =
        lessonsOf(4).firstWhere((x) => x['lessonId'] == 'u4-l11')['charCards'] as Map;
    expect((cards['芦'] as Map)['meaning'], isNot('一种能长出葫芦的植物'));
  });

  test('hintForChar 只取当前字那一句', () {
    const h = '晃可以组成「晃眼」；坡可以组成「山坡」。';
    expect(CharCardPager.hintForChar(h, '晃'), '晃可以组成「晃眼」。');
    expect(CharCardPager.hintForChar(h, '坡'), '坡可以组成「山坡」。');
    expect(CharCardPager.hintForChar(h, '招'), isNull);
    expect(CharCardPager.hintForChar(null, '晃'), isNull);
  });

  testWidgets('翻字时提示句跟着换', (t) async {
    final l = UnitLearn.fromJson(units[1]!).lessons.first;
    final s = l.screens.firstWhere(
      (x) => x.hint != null && l.cardsFor(x).length > 1,
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CharCardPager(cards: l.cardsFor(s), hint: s.hint),
          ),
        ),
      ),
    );
    String shown() =>
        (t.widget(find.byKey(const ValueKey('char-card-hint'))) as Text).data!;
    expect(shown().startsWith(l.cardsFor(s)[0].char), isTrue);
    await t.tap(find.byKey(const ValueKey('char-card-next')));
    await t.pump();
    final second = l.cardsFor(s)[1].char;
    if (s.hint!.contains('$second可以组成')) {
      expect(shown().startsWith(second), isTrue);
    }
  });
}
