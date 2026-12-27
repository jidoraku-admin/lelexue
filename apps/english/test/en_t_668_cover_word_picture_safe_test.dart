import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/unit_repository.dart';
import 'package:lelexue_english/domain/cover_word_round.dart';

// EN-T-668：遮词自测——同局不出意思相近的词（dad 与 father）；虚词、家人词不用来按图选；拼写只出图能表达的词。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('图弱的虚词和家人词被识别出来', () {
    for (final w in [
      'new',
      'us',
      'need',
      'can',
      'good',
      'animal',
      'father',
      'dad',
    ]) {
      expect(CoverWordRound.pictureWeak(w), isTrue, reason: w);
    }
    for (final w in ['apple', 'cat', 'eye', 'seven']) {
      expect(CoverWordRound.pictureWeak(w), isFalse, reason: w);
    }
  });

  test('U2 多个种子：同局不同时出 dad/father、grandpa/grandfather 等同义词', () async {
    final unit = await const UnitRepository().load(
      'assets/data/pep/unit2.json',
    );
    const groups = [
      {'mother', 'mum'},
      {'father', 'dad'},
      {'grandmother', 'grandma'},
      {'grandfather', 'grandpa'},
    ];
    for (var seed = 0; seed < 40; seed++) {
      for (final spell in [true, false]) {
        final r = CoverWordRound(
          unit.words,
          coverZh: false,
          seed: seed,
          spell: spell,
        );
        final got = {for (final i in r.items) i.word.en};
        for (final g in groups) {
          expect(
            got.intersection(g).length,
            lessThan(2),
            reason: 'seed $seed $got',
          );
        }
      }
    }
  });

  for (var u = 1; u <= 6; u++) {
    test('U$u：拼写题不含图弱的虚词', () async {
      final unit = await const UnitRepository().load(
        'assets/data/pep/unit$u.json',
      );
      for (var seed = 0; seed < 20; seed++) {
        final r = CoverWordRound(
          unit.words,
          coverZh: false,
          seed: seed,
          spell: true,
        );
        for (final i in r.items.where((i) => i.tiles.isNotEmpty)) {
          for (final bad in [
            'new',
            'us',
            'need',
            'can',
            'good',
            'animal',
            'big',
            'small',
          ]) {
            expect(i.word.en, isNot(bad), reason: 'U$u seed $seed');
          }
        }
      }
    });
  }
}
