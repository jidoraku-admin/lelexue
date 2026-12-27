import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/unit_repository.dart';
import 'package:lelexue_english/domain/cover_word_round.dart';

// EN-T-652：遮词自测——遮英文改成看中文和图拼单词（字母牌），遮中文的选项带图；六个单元整局能拼到结算。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (var u = 1; u <= 6; u++) {
    test('U$u 遮英文拼写：整局拼完，一次拼对计一次做对', () async {
      final unit = await const UnitRepository().load(
        'assets/data/pep/unit$u.json',
      );
      final r = CoverWordRound(unit.words, coverZh: false, spell: true);
      expect(r.total, greaterThan(0));
      while (!r.finished) {
        expect(r.isSpell, isTrue, reason: 'U$u 应是拼写题');
        final en = r.current.en;
        expect(RegExp(r'^[a-z]+$').hasMatch(en), isTrue, reason: en);
        // 字母牌包含词的全部字母，另加 2 个干扰字母。
        expect(r.tiles.length, en.length + 2, reason: en);
        for (final ch in en.split('')) {
          final i = List.generate(
            r.tiles.length,
            (k) => k,
          ).firstWhere((k) => r.tiles[k] == ch && !r.usedTiles.contains(k));
          expect(r.tapTile(i), isTrue);
        }
        expect(r.revealed, isTrue);
        r.next();
      }
      expect(r.firstTry, r.total);
    });
  }

  test('点错字母记一次错，同一位置错 2 次后提示该点哪张牌，一局不算一次做对', () async {
    final unit = await const UnitRepository().load(
      'assets/data/pep/unit1.json',
    );
    final r = CoverWordRound(unit.words, coverZh: false, spell: true);
    final en = r.current.en;
    final wrong = List.generate(
      r.tiles.length,
      (k) => k,
    ).firstWhere((k) => r.tiles[k] != en[0]);
    expect(r.tapTile(wrong), isFalse);
    expect(r.hintTile, isNull);
    expect(r.tapTile(wrong), isFalse);
    final h = r.hintTile;
    expect(h, isNotNull);
    expect(r.tiles[h!], en[0]);
    for (var i = 0; i < en.length; i++) {
      final k = List.generate(
        r.tiles.length,
        (k) => k,
      ).firstWhere((k) => r.tiles[k] == en[i] && !r.usedTiles.contains(k));
      r.tapTile(k);
    }
    expect(r.revealed, isTrue);
    expect(r.firstTry, 0);
  });

  test('遮中文：每个选项都配了对应的词（按图选用）', () async {
    final unit = await const UnitRepository().load(
      'assets/data/pep/unit3.json',
    );
    final r = CoverWordRound(unit.words, coverZh: true);
    for (final it in r.items) {
      expect(it.optionWords.length, it.options.length);
      for (var i = 0; i < it.options.length; i++) {
        expect(it.optionWords[i].zh, it.options[i]);
      }
    }
  });
}
