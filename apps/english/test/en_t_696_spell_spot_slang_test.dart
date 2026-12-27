import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/spell_spot_round.dart';

void main() {
  test('找拼写错：slx 的改正选项代入后不出现 sux、sox', () {
    final it = SpellSpotItem(id: 'six', word: 'six', shown: 'slx', zh: '六');
    final forms = [for (final c in it.options) 's${c}x'];
    expect(forms.contains('sux'), isFalse);
    expect(forms.contains('sox'), isFalse);
    expect(it.options.length, 3);
    expect(it.options.contains('i'), isTrue);
  });

  test('找拼写错：con、nile、sux 这类词形被当作不能用的词形', () {
    expect(spellSpotIsWordForm('con'), isTrue);
    expect(spellSpotIsWordForm('nile'), isTrue);
    expect(spellSpotIsWordForm('sux'), isTrue);
    final a = SpellSpotItem(id: 'ten', word: 'ten', shown: 'cen', zh: '十');
    expect(a.options.length, 3);
  });
}
